import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter/material.dart' show DateTimeRange;
import 'package:http/http.dart' show ClientException;
import 'package:mapalus_flutter_commons/services/logging_service.dart';
import 'package:mapalus_flutter_commons/shared/app_exception.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

typedef DbRow = Map<String, dynamic>;

/// The only door to the database. Every failure is thrown as an [AppException]: a refused write must
/// never look like a success.
class SupabaseService {
  SupabaseService(this._client, {required ScopedLogger logger}) : _log = logger;

  final SupabaseClient _client;
  final ScopedLogger _log;

  /// The most rows the API returns at once.
  @visibleForTesting
  int pageSize = 1000;

  /// [equals] with a null value matches empty columns. Newest first unless [orderBy] says otherwise.
  /// Without a [limit] it returns every row, asking for [pageSize] at a time. [oneOf] keeps the rows whose
  /// column has one of the values, [nameOrPhone] those with this text in their name or phone, and [since]
  /// those whose column has that moment or a later one.
  Future<List<DbRow>> select(
    String table, {
    Map<String, Object?> equals = const {},
    Map<String, List<Object>> oneOf = const {},
    String nameOrPhone = '',
    DateTimeRange? createdIn,
    (String column, DateTime moment)? since,
    String orderBy = 'created_at',
    bool ascending = false,
    int limit = 0,
  }) => run('select $table $equals', () async {
    var query = _client.from(table).select();
    for (final MapEntry(:key, :value) in equals.entries) {
      query = value == null ? query.isFilter(key, null) : query.eq(key, value);
    }
    for (final MapEntry(:key, :value) in oneOf.entries) {
      query = query.inFilter(key, value);
    }
    if (nameOrPhone.isNotEmpty) {
      final pattern = _containing(nameOrPhone);
      query = query.or('name.ilike.$pattern,phone.ilike.$pattern');
    }
    if (createdIn != null) {
      query = query
          .gte('created_at', createdIn.start.toUtc().toIso8601String())
          .lte('created_at', createdIn.end.toUtc().toIso8601String());
    }
    if (since case (final column, final moment)) {
      query = query.gte(column, moment.toUtc().toIso8601String());
    }
    final sorted = query
        .order(
          orderBy,
          ascending: ascending,
          // Never empty, but only in this order do the indexes serve the newest rows.
          nullsFirst: orderBy == 'created_at' && !ascending,
        )
        // Keeps equal rows in one order across pages.
        .order('id');
    final rows = <DbRow>[];
    while (true) {
      final wanted = limit > 0 ? min(pageSize, limit - rows.length) : pageSize;
      final page = await sorted.range(rows.length, rows.length + wanted - 1);
      rows.addAll(page);
      if (page.length < wanted || rows.length == limit) return rows;
    }
  });

  /// A quoted `ilike` pattern in which what the user typed has no special meaning.
  static String _containing(String text) {
    final literal = text.replaceAllMapped(
      RegExp(r'[\\%_]'),
      (m) => '\\${m[0]}',
    );
    final quoted = '%$literal%'.replaceAllMapped(
      RegExp(r'[\\"]'),
      (m) => '\\${m[0]}',
    );
    return '"$quoted"';
  }

  Future<DbRow?> selectById(String table, String id) async {
    if (id.isEmpty) return null;
    return run(
      'select $table $id',
      () => _client.from(table).select().eq('id', id).maybeSingle(),
    );
  }

  /// The value of one `app_config` row, or null if it is not set.
  Future<Object?> config(String key) => run('config $key', () async {
    final row = await _client
        .from('app_config')
        .select('value')
        .eq('key', key)
        .maybeSingle();
    return row?['value'];
  });

  Future<void> setConfig(String key, Object value) => run(
    'setConfig $key',
    () => _client
        .from('app_config')
        .update({'value': value})
        .eq('key', key)
        .select('key')
        .single(),
  );

  Future<DbRow> insert(String table, DbRow values) => run(
    'insert $table',
    () => _client.from(table).insert(values).select().single(),
  );

  /// Adds a row whose [id] the app made. Sending the same id again, after a lost answer, updates that
  /// row instead of adding a second one. [fixed] columns are sent only when the row is new.
  Future<DbRow> create(
    String table,
    String id,
    DbRow values, {
    DbRow fixed = const {},
  }) async {
    try {
      return await insert(table, {'id': id, ...fixed, ...values});
    } on AppException catch (e) {
      if (e.code != 'duplicate') rethrow;
      return update(table, id, values);
    }
  }

  /// Send only columns the user may edit. Asking for the row back turns "no row you may change" into
  /// an error; the database reports that as success otherwise. With [when], only a row that still has
  /// those values is changed.
  Future<DbRow> update(
    String table,
    String id,
    DbRow values, {
    Map<String, Object> when = const {},
  }) => run(
    'update $table $id',
    () => _client
        .from(table)
        .update(values)
        .match({'id': id, ...when})
        .select()
        .single(),
  );

  Future<void> updateWhere(
    String table,
    Map<String, Object> equals,
    DbRow values,
  ) => run(
    'update $table $equals',
    () => _client.from(table).update(values).match(equals),
  );

  Future<void> delete(String table, String id) async {
    await run(
      'delete $table $id',
      () => _client.from(table).delete().eq('id', id).select('id').single(),
    );
    _deleted.add(table);
  }

  /// [equals] keeps the matching rows of a function that returns a table.
  Future<dynamic> rpc(
    String name, [
    DbRow params = const {},
    Map<String, Object> equals = const {},
  ]) => run(
    name,
    () async => await _client.rpc<dynamic>(name, params: params).match(equals),
  );

  /// Calls an Edge Function as the current user.
  Future<void> invoke(String name, [DbRow? body]) =>
      run(name, () => _client.functions.invoke(name, body: body));

  // ── Live data ──────────────────────────────────────────────────────────────

  static const _firstRetry = Duration(seconds: 5);
  static const _slowestRetry = Duration(minutes: 1);

  final _deleted = StreamController<String>.broadcast();
  final _liveStreams = <StreamController<dynamic>>{};
  var _channelCount = 0;

  /// Emits [fetch] now and again after every change to [table], limited to rows [where] a column has
  /// a value. Refetching keeps the result equal to the query; the client's own `stream()` keeps rows
  /// that stopped matching.
  Stream<T> watch<T>(
    String table,
    Future<T> Function() fetch, {
    (String column, String value)? where,
  }) => _live(
    table,
    fetch,
    // Deletes never reach a filtered subscription, so our own are announced here.
    deleted: _deleted.stream.where((t) => t == table),
    open: (changed) => _client
        .channel('$table-${_channelCount++}')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: table,
          filter: where == null
              ? null
              : PostgresChangeFilter(
                  type: PostgresChangeFilterType.eq,
                  column: where.$1,
                  value: where.$2,
                ),
          callback: (_) => changed(),
        ),
  );

  /// Like [watch], but refetches when the database pings the private channel [topic].
  // ponytail: one listener per topic at a time, a second one disconnects the first; share the stream
  // if two screens ever need it.
  Stream<T> watchPings<T>(String topic, Future<T> Function() fetch) => _live(
    topic,
    fetch,
    open: (changed) => _client
        .channel(topic, opts: const RealtimeChannelConfig(private: true))
        .onBroadcast(event: 'changed', callback: (_) => changed()),
  );

  Stream<T> _live<T>(
    String name,
    Future<T> Function() fetch, {
    required RealtimeChannel Function(void Function() changed) open,
    Stream<void>? deleted,
  }) {
    late final StreamController<T> out;
    StreamSubscription<void>? deletedSub;
    RealtimeChannel? channel;
    Timer? refetchTimer;
    Timer? reconnectTimer;
    var retryIn = _firstRetry;
    var fetching = false;
    var stale = false;

    Future<void> refetch() async {
      stale = true;
      if (fetching) return; // a burst of changes becomes one more fetch
      fetching = true;
      while (stale && !out.isClosed) {
        stale = false;
        try {
          final value = await fetch();
          if (!out.isClosed) out.add(value);
        } catch (e, st) {
          if (out.isClosed) break;
          out.addError(e, st);
          refetchTimer?.cancel();
          refetchTimer = Timer(_firstRetry, refetch);
        }
      }
      fetching = false;
    }

    void connect() {
      if (out.isClosed) return;
      final current = channel = open(refetch);
      current
          // "subscribed" comes before the database starts sending changes; this comes after.
          .onSystemEvents((payload) {
            if (payload is Map && payload['status'] == 'ok') refetch();
          })
          .subscribe((status, error) {
            if (!identical(channel, current)) return;
            if (status == RealtimeSubscribeStatus.subscribed) {
              retryIn = _firstRetry;
              refetch(); // whatever changed while we were away
              return;
            }
            _log.warning('live $name', '${status.name} $error');
            channel = null;
            unawaited(_client.removeChannel(current));
            reconnectTimer?.cancel();
            reconnectTimer = Timer(retryIn, connect);
            retryIn = Duration(
              seconds: min(retryIn.inSeconds * 2, _slowestRetry.inSeconds),
            );
          });
    }

    out = StreamController<T>(
      onListen: () {
        deletedSub = deleted?.listen((_) => refetch());
        refetch();
        connect();
      },
      onCancel: () {
        _liveStreams.remove(out);
        unawaited(out.close());
        refetchTimer?.cancel();
        reconnectTimer?.cancel();
        unawaited(deletedSub?.cancel());
        final last = channel;
        channel = null;
        if (last != null) unawaited(_client.removeChannel(last));
      },
    );
    _liveStreams.add(out);
    return out.stream;
  }

  /// Hands the current login to realtime, which otherwise keeps using an expired one.
  Future<void> refreshLiveLogin() => _client.realtime.setAuth(null);

  /// On sign-out: ends every live stream, so none keeps the previous user's access.
  Future<void> closeLiveStreams() async {
    for (final stream in _liveStreams.toList()) {
      unawaited(stream.close());
    }
    _liveStreams.clear();
    await _client.removeAllChannels();
    _client.realtime.accessToken = null; // a guest must not join with it
  }

  // ───────────────────────────────────────────────────────────────────────────

  Future<T> run<T>(
    String operation,
    Future<T> Function() body, {
    Duration timeout = const Duration(seconds: 20),
  }) async {
    try {
      final result = await body().timeout(timeout);
      _log.debug(operation);
      return result;
    } catch (e, st) {
      _log.error(operation, error: e, stackTrace: st);
      Error.throwWithStackTrace(_toAppException(e), st);
    }
  }

  static final _raisedByUs = RegExp(r'^[a-z_]+$');

  static AppException _toAppException(Object e) => switch (e) {
    AppException() => e,
    PostgrestException(code: 'PGRST116') => const AppException('not_found'),
    PostgrestException(code: '23505') => AppException(
      'duplicate',
      detail: '$e',
    ),
    PostgrestException(:final message, :final details)
        when _raisedByUs.hasMatch(message) =>
      AppException(message, detail: details?.toString()),
    FunctionException(details: {'error': final String code}) => AppException(
      code,
    ),
    FunctionsFetchException() ||
    SocketException() ||
    ClientException() ||
    TimeoutException() => const AppException('network'),
    _ => AppException('unknown', detail: '$e'),
  };
}
