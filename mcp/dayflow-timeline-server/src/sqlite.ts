import { execFile } from "node:child_process";
import { access } from "node:fs/promises";
import { constants } from "node:fs";
import { promisify } from "node:util";

const execFileAsync = promisify(execFile);

export async function queryJson(dbPath: string, sql: string): Promise<unknown[]> {
  try {
    await access(dbPath, constants.R_OK);
  } catch {
    throw new Error(`Dayflow database is unavailable at ${dbPath}`);
  }

  try {
    const { stdout } = await execFileAsync("sqlite3", ["-readonly", "-json", dbPath, sql], {
      maxBuffer: 10 * 1024 * 1024,
    });
    const trimmed = stdout.trim();
    if (trimmed.length === 0) {
      return [];
    }
    const parsed: unknown = JSON.parse(trimmed);
    return Array.isArray(parsed) ? parsed : [];
  } catch (error) {
    const message = error instanceof Error ? error.message : String(error);
    throw new Error(`SQLite query failed: ${message}`);
  }
}
