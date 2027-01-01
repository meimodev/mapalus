import { handle, rpc, setPhone } from "./handler.ts";

Deno.serve((req) => handle(req, { rpc, setPhone }));
