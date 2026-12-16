import { execFile } from "node:child_process";
import { readFile } from "node:fs/promises";
import { createServer } from "node:net";
import { homedir } from "node:os";
import { join } from "node:path";
import { setTimeout as sleep } from "node:timers/promises";
import { promisify } from "node:util";
import { z } from "zod";

const exec = promisify(execFile);
const index = z.int().positive();
const name = z.string().min(1);
const placement = z.object({
  app: name,
  output: name,
  workspace: index,
  column: index,
  width: z.number().positive(),
  pixels: z.boolean().optional(),
  existingAppId: name.optional(),
});
export const layoutSchema = z
  .array(placement)
  .min(1, "No tiled windows to save");
export type Layout = z.infer<typeof layoutSchema>;
type Placement = Layout[number];

const application = z.object({
  appId: z.string(),
  title: name.optional(),
  command: z.array(z.string()).min(1),
});
const configSchema = z.object({
  apps: z.record(name, application),
  niri: name,
  systemdRun: name,
});
type Config = z.infer<typeof configSchema>;

export const configDir = join(
  process.env.XDG_CONFIG_HOME || join(homedir(), ".config"),
  "app-presets",
);

export async function config() {
  const path = join(configDir, "config.json");
  return configSchema.parse(JSON.parse(await readFile(path, "utf8")));
}

const windows = z.array(
  z.object({
    id: z.int(),
    app_id: z.string().nullable(),
    title: z.string().nullable(),
    workspace_id: z.int().nullable(),
    is_focused: z.boolean(),
    is_floating: z.boolean(),
    layout: z.object({
      pos_in_scrolling_layout: z.tuple([index, index]).nullable(),
      tile_size: z.tuple([z.number(), z.number()]),
    }),
  }),
);
type Window = z.infer<typeof windows>[number];
const workspaces = z.array(
  z.object({ id: z.int(), idx: index, output: name.nullable() }),
);
const outputs = z.record(
  name,
  z.object({ logical: z.object({ width: index }).nullable() }),
);

async function query<T>(
  cfg: Config,
  resource: string,
  schema: z.ZodType<T>,
): Promise<T> {
  const { stdout } = await exec(cfg.niri, ["msg", "-j", resource]);
  return schema.parse(JSON.parse(stdout));
}

async function snapshot(cfg: Config) {
  const [all, spaces] = await Promise.all([
    query(cfg, "windows", windows),
    query(cfg, "workspaces", workspaces),
  ]);
  return {
    focus: all.find((w) => w.is_focused)?.id,
    tiled: all.filter(
      (w) => !w.is_floating && w.layout.pos_in_scrolling_layout,
    ),
    spaces: new Map(spaces.map((s) => [s.id, s])),
  };
}

function matches(w: Window, app: { appId: string; title?: string }) {
  return (
    (w.app_id ?? "") === app.appId &&
    (app.title === undefined || w.title === app.title)
  );
}

function order(a: Placement, b: Placement) {
  return (
    a.output.localeCompare(b.output) ||
    a.workspace - b.workspace ||
    a.column - b.column
  );
}

export async function capture(): Promise<Layout> {
  const cfg = await config();
  const { tiled, spaces } = await snapshot(cfg);
  return layoutSchema
    .parse(
      tiled.map((w) => {
        const space = spaces.get(w.workspace_id ?? -1);
        const position = w.layout.pos_in_scrolling_layout;
        if (!space?.output || !position)
          throw new Error("Workspace changed during capture. Try again.");
        if (position[1] !== 1)
          throw new Error(
            "Separate stacked windows into individual columns before saving",
          );
        const app = Object.keys(cfg.apps).find((key) =>
          matches(w, cfg.apps[key]),
        );
        if (!app && !w.app_id)
          throw new Error("Cannot identify a window without an app ID");
        // Niri reports tile pixels, not the original percentage. Preserve the measured width.
        return {
          app: app ?? w.app_id,
          ...(!app && { existingAppId: w.app_id }),
          output: space.output,
          workspace: space.idx,
          column: position[0],
          width: Math.round(w.layout.tile_size[0]),
          pixels: true,
        };
      }),
    )
    .sort(order);
}

async function resolveWindow(
  cfg: Config,
  entry: Placement,
  selected: Map<number, Placement>,
) {
  const app = entry.existingAppId
    ? { appId: entry.existingAppId }
    : Object.hasOwn(cfg.apps, entry.app)
      ? cfg.apps[entry.app]
      : undefined;
  if (!app) throw new Error("Unknown application");
  const find = async () => {
    const { tiled, spaces } = await snapshot(cfg);
    const candidates = tiled.filter(
      (w) => !selected.has(w.id) && matches(w, app),
    );
    return (
      candidates.find((w) => {
        const space = spaces.get(w.workspace_id ?? -1);
        return (
          space?.output === entry.output &&
          space.idx === entry.workspace &&
          w.layout.pos_in_scrolling_layout?.[0] === entry.column
        );
      }) ?? candidates[0]
    );
  };
  const existing = await find();
  if (existing) return existing.id;
  if (!("command" in app)) throw new Error("Open this application first");
  await exec(cfg.systemdRun, [
    "--user",
    "--collect",
    "--service-type=exec",
    "--property=ExitType=cgroup",
    "--property=PartOf=graphical-session.target",
    "--expand-environment=no",
    "--setenv=PATH",
    "--",
    ...app.command,
  ]);
  const deadline = Date.now() + 60_000;
  while (Date.now() < deadline) {
    await sleep(200);
    const opened = await find();
    if (opened) return opened.id;
  }
  throw new Error("No tiled window appeared within 60 seconds");
}

async function restore(cfg: Config, layout: Layout) {
  const monitors = await query(cfg, "outputs", outputs);
  for (const { output } of layout) {
    if (!monitors[output]?.logical)
      throw new Error(`Display ${output} is unavailable`);
  }
  const { focus } = await snapshot(cfg);
  const action = async (...args: string[]) => {
    await exec(cfg.niri, ["msg", "action", ...args]);
  };
  const failures: string[] = [];
  const selected = new Map<number, Placement>();

  try {
    for (const entry of [...layout].sort(order)) {
      try {
        const id = await resolveWindow(cfg, entry, selected);
        selected.set(id, entry);
      } catch (error) {
        failures.push(
          `${entry.app}: ${error instanceof Error ? error.message : error}`,
        );
      }
    }
    const { tiled: current } = await snapshot(cfg);
    for (const w of current) {
      if (!selected.has(w.id)) continue;
      const stacked = current.some(
        (other) =>
          other.id !== w.id &&
          other.workspace_id === w.workspace_id &&
          other.layout.pos_in_scrolling_layout?.[0] ===
            w.layout.pos_in_scrolling_layout?.[0],
      );
      if (stacked)
        throw new Error(
          "Separate stacked windows into individual columns before applying",
        );
    }
    // Complete all workspace moves before ordering columns, as incoming windows can displace them.
    for (const [id, entry] of selected) {
      const { tiled, spaces } = await snapshot(cfg);
      const w = tiled.find((w) => w.id === id);
      const space = spaces.get(w?.workspace_id ?? -1);
      if (space?.output !== entry.output)
        await action(
          "move-window-to-monitor",
          "--id",
          String(id),
          entry.output,
        );
      if (space?.output !== entry.output || space.idx !== entry.workspace)
        await action(
          "move-window-to-workspace",
          "--window-id",
          String(id),
          "--focus",
          "false",
          String(entry.workspace),
        );
    }
    for (const [id, entry] of selected) {
      const w = (await snapshot(cfg)).tiled.find((w) => w.id === id);
      if (!w) {
        failures.push(`${entry.app} closed`);
        continue;
      }
      const move = w.layout.pos_in_scrolling_layout?.[0] !== entry.column;
      if (
        !move &&
        entry.pixels &&
        Math.abs(w.layout.tile_size[0] - entry.width) < 1
      )
        continue;
      await action("focus-window", "--id", String(id));
      if ((await snapshot(cfg)).focus !== id)
        throw new Error(`Could not focus ${entry.app}`);
      if (move) await action("move-column-to-index", String(entry.column));
      await action(
        "set-column-width",
        entry.pixels ? String(entry.width) : entry.width + "%",
      );
    }
    const result = await snapshot(cfg);
    for (const [id, entry] of selected) {
      const w = result.tiled.find((w) => w.id === id);
      const space = result.spaces.get(w?.workspace_id ?? -1);
      const width = w?.layout.tile_size[0] ?? 0;
      const correctWidth = entry.pixels
        ? Math.abs(width - entry.width) <= 5
        : Math.abs(
            (width * 100) / monitors[entry.output].logical!.width - entry.width,
          ) <= 5;
      if (
        space?.output !== entry.output ||
        space.idx !== entry.workspace ||
        w?.layout.pos_in_scrolling_layout?.[0] !== entry.column ||
        !correctWidth
      )
        failures.push(`${entry.app}: placement mismatch`);
    }
  } finally {
    if (
      focus !== undefined &&
      (await query(cfg, "windows", windows)).some(
        (w) => w.id === focus && !w.is_focused,
      )
    )
      await action("focus-window", "--id", String(focus));
  }
  if (failures.length) throw new Error(failures.join("\n"));
}

export async function apply(layout: Layout) {
  // An abstract Unix socket is released even if the extension process exits unexpectedly.
  const lock = createServer((socket) => socket.destroy());
  await new Promise<void>((resolve, reject) => {
    lock.once("error", (error: NodeJS.ErrnoException) =>
      reject(
        error.code === "EADDRINUSE"
          ? new Error("Another preset is already running")
          : error,
      ),
    );
    lock.listen("\0app-presets-" + process.getuid?.(), resolve);
  });
  try {
    await restore(await config(), layout);
  } finally {
    lock.close();
  }
}
