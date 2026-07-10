import { homedir } from "node:os";
import { join } from "node:path";

export interface RuntimeConfig {
  dbPath: string;
}

export function resolveConfig(env: NodeJS.ProcessEnv = process.env): RuntimeConfig {
  return {
    dbPath:
      env.DAYFLOW_DB_PATH ??
      join(homedir(), "Library", "Application Support", "Dayflow", "chunks.sqlite"),
  };
}
