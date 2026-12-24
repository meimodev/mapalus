import { createRemoteJWKSet } from "jose";
import { handle, setRoleClaim } from "./handler.ts";

const keys = createRemoteJWKSet(
  new URL("https://www.googleapis.com/service_accounts/v1/jwk/securetoken@system.gserviceaccount.com"),
);

Deno.serve((req) => handle(req, keys, setRoleClaim));
