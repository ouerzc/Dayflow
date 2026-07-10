import { pathToFileURL } from "node:url";
import { McpServer } from "@modelcontextprotocol/sdk/server/mcp.js";
import { StdioServerTransport } from "@modelcontextprotocol/sdk/server/stdio.js";
import { resolveConfig, type RuntimeConfig } from "./config.js";
import {
  getObservationsTool,
  getTimelineTool,
  observationsInputSchema,
  timelineInputSchema,
} from "./tools.js";

export function createDayflowTimelineServer(config: RuntimeConfig): McpServer {
  const server = new McpServer({
    name: "dayflow-timeline",
    version: "0.1.0",
  });

  server.registerTool(
    "get_timeline",
    {
      title: "Get Dayflow Timeline",
      description:
        "Fetch Dayflow timeline cards for a single Dayflow day or inclusive date range. Returns text-only structured JSON and optional markdown.",
      inputSchema: timelineInputSchema,
      annotations: {
        readOnlyHint: true,
        destructiveHint: false,
        idempotentHint: true,
      },
    },
    async (args) => getTimelineTool(args, config)
  );

  server.registerTool(
    "get_observations",
    {
      title: "Get Dayflow Observations",
      description:
        "Fetch raw Dayflow observations for a single Dayflow day or inclusive date range. Returns text-only structured JSON.",
      inputSchema: observationsInputSchema,
      annotations: {
        readOnlyHint: true,
        destructiveHint: false,
        idempotentHint: true,
      },
    },
    async (args) => getObservationsTool(args, config)
  );

  return server;
}

export async function runStdioServer(config: RuntimeConfig = resolveConfig()): Promise<void> {
  const server = createDayflowTimelineServer(config);
  const transport = new StdioServerTransport();
  await server.connect(transport);
  console.error(`Dayflow Timeline MCP server running with database: ${config.dbPath}`);
}

if (isMainModule()) {
  runStdioServer().catch((error) => {
    const message = error instanceof Error ? error.stack ?? error.message : String(error);
    console.error(message);
    process.exit(1);
  });
}

function isMainModule(): boolean {
  const entry = process.argv[1];
  return entry ? import.meta.url === pathToFileURL(entry).href : false;
}
