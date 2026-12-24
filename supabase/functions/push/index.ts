import { deleteTokens, handle, secretMatches, sendAll } from "./handler.ts";

Deno.serve((req) => handle(req, { secretMatches, sendAll, deleteTokens }));
