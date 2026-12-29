import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// How much of a long list is loaded. The database searches and sorts it, so a page must not count or look
/// something up in the rows it has: they are only the first ones.
typedef ListWindow = ({String search, int rows});

/// One per list, by a name such as `partners`. It starts over once nothing uses the list any more.
final listWindowProvider = NotifierProvider.autoDispose
    .family<ListWindowNotifier, ListWindow, String>(ListWindowNotifier.new);

class ListWindowNotifier extends Notifier<ListWindow> {
  ListWindowNotifier(this.list);
  final String list;

  static const _step = 50;
  Timer? _typing;

  @override
  ListWindow build() {
    ref.onDispose(() => _typing?.cancel());
    return (search: '', rows: _step);
  }

  /// Waits for a pause in the typing.
  void search(String text) {
    _typing?.cancel();
    _typing = Timer(
      const Duration(milliseconds: 300),
      () => state = (search: text.trim(), rows: _step),
    );
  }

  void more() => state = (search: state.search, rows: state.rows + _step);
}

typedef ListPage<T> = ({List<T> rows, bool more});

/// Ask for one row more than the window has, and this tells whether there is more to load.
ListPage<T> pageOf<T>(List<T> loaded, ListWindow window) => (
  rows: loaded.take(window.rows).toList(),
  more: loaded.length > window.rows,
);
