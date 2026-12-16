import { open, readFile, realpath, rename, unlink } from "node:fs/promises";
import { join } from "node:path";
import { isDeepStrictEqual } from "node:util";
import { z } from "zod";
import { config, configDir, layoutSchema, type Layout } from "./layout";

export type Presets = Record<string, Layout>;
const file = join(configDir, "app-presets.json");
const name = z
  .string()
  .min(1)
  .refine((value) => value === value.trim() && value !== "__proto__");
const width = z.union([
  z.number().positive().max(100),
  z.string().regex(/^[1-9]\d*px$/),
]);
const column = z.union([
  name,
  z.strictObject({ app: name, width: width.optional() }),
  z.strictObject({ appId: name, width: width.optional() }),
]);
const schema = z.record(name, z.record(name, z.array(z.array(column)).min(1)));
type Outputs = z.infer<typeof schema>[string];

function decode(outputs: Outputs, apps: Set<string>): Layout {
  return layoutSchema.parse(
    Object.entries(outputs).flatMap(([output, spaces]) =>
      spaces.flatMap((columns, i) =>
        columns.map((value, j) => {
          const entry = typeof value === "string" ? { app: value } : value;
          if ("app" in entry && !apps.has(entry.app))
            throw new Error(`Unknown application: ${entry.app}`);
          const width = entry.width ?? 100;
          return {
            ...("app" in entry
              ? { app: entry.app }
              : { app: entry.appId, existingAppId: entry.appId }),
            output,
            workspace: i + 1,
            column: j + 1,
            ...(typeof width === "string"
              ? { width: parseInt(width, 10), pixels: true }
              : { width }),
          };
        }),
      ),
    ),
  );
}

function encode(layout: Layout): Outputs {
  const outputs: Outputs = Object.create(null);
  for (const entry of layout) {
    const spaces = (outputs[entry.output] ??= []);
    while (spaces.length < entry.workspace) spaces.push([]);
    const columns = spaces[entry.workspace - 1];
    if (columns.length + 1 !== entry.column)
      throw new Error("Window order changed during capture. Try again.");
    const width = entry.pixels ? `${entry.width}px` : entry.width;
    columns.push(
      entry.existingAppId
        ? { appId: entry.existingAppId, width }
        : width === 100
          ? entry.app
          : { app: entry.app, width },
    );
  }
  return outputs;
}

async function read(path: string) {
  const [raw, cfg] = await Promise.all([readFile(path, "utf8"), config()]);
  const data = schema.parse(JSON.parse(raw));
  const apps = new Set(Object.keys(cfg.apps));
  const presets = Object.fromEntries(
    Object.entries(data).map(([key, outputs]) => [key, decode(outputs, apps)]),
  );
  return { presets, data };
}

export async function loadPresets(): Promise<Presets> {
  return (await read(file)).presets;
}

export async function savePresets(
  previous: Presets,
  next: Presets,
): Promise<void> {
  // Resolve Home Manager's link chain before replacing the file in the checkout.
  const target = await realpath(file);
  const temporary = target + ".tmp";
  const handle = await open(temporary, "wx");
  try {
    const { presets, data } = await read(target);
    if (!isDeepStrictEqual(previous, presets))
      throw new Error("Presets changed on disk. Reload before saving.");
    const updated = Object.fromEntries(
      Object.entries(next).map(([key, layout]) => [
        key,
        isDeepStrictEqual(previous[key], layout) ? data[key] : encode(layout),
      ]),
    );
    await handle.writeFile(
      JSON.stringify(schema.parse(updated), null, 2) + "\n",
    );
    await rename(temporary, target);
  } catch (error) {
    await unlink(temporary);
    throw error;
  } finally {
    await handle.close();
  }
}
