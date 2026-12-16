import {
  Action,
  ActionPanel,
  Alert,
  confirmAlert,
  Form,
  Icon,
  List,
  showToast,
  Toast,
  useNavigation,
} from "@vicinae/api";
import { useEffect, useRef, useState } from "react";
import { apply, capture } from "./layout";
import { loadPresets, savePresets, type Presets } from "./presets";

function SaveForm({
  names,
  save,
}: {
  names: string[];
  save: (name: string) => Promise<boolean>;
}) {
  const { pop } = useNavigation();
  const [name, setName] = useState("");
  const [error, setError] = useState<string>();
  const [busy, setBusy] = useState(false);
  const pending = useRef(false);

  async function submit() {
    if (pending.current) return;
    const trimmed = name.trim();
    if (!trimmed || names.includes(trimmed)) {
      setError(trimmed ? "A preset already uses this name" : "Enter a name");
      return;
    }
    pending.current = true;
    setBusy(true);
    try {
      if (await save(trimmed)) pop();
    } finally {
      pending.current = false;
      setBusy(false);
    }
  }

  return (
    <Form
      navigationTitle="Save Current Layout"
      isLoading={busy}
      actions={
        <ActionPanel>
          <Action.SubmitForm title="Save Layout" onSubmit={submit} />
        </ActionPanel>
      }
    >
      <Form.TextField
        id="name"
        title="Name"
        value={name}
        onChange={(value) => {
          setName(value);
          setError(undefined);
        }}
        error={error}
        autoFocus
      />
    </Form>
  );
}

export default function AppPresets() {
  const [saved, setSaved] = useState<Presets>({});
  const [loaded, setLoaded] = useState(false);
  const [busy, setBusy] = useState(false);
  const running = useRef(false);
  const { push } = useNavigation();

  async function run(
    title: string,
    operation: () => Promise<void | boolean>,
    silent = false,
  ): Promise<boolean> {
    if (running.current) return false;
    running.current = true;
    setBusy(true);
    let toast: Toast | undefined;
    try {
      if (!silent)
        toast = await showToast({ style: Toast.Style.Animated, title });
      const result = await operation();
      if (result === false) {
        await toast?.hide();
        return false;
      }
      if (toast) toast.style = Toast.Style.Success;
      return true;
    } catch (error) {
      if (toast) {
        toast.style = Toast.Style.Failure;
        toast.message = error instanceof Error ? error.message : String(error);
      } else if (silent) {
        await showToast({
          style: Toast.Style.Failure,
          title,
          message: error instanceof Error ? error.message : String(error),
        });
      }
      return false;
    } finally {
      running.current = false;
      setBusy(false);
    }
  }

  async function load() {
    await run(
      "Loading presets",
      async () => {
        setSaved(await loadPresets());
        setLoaded(true);
      },
      true,
    );
  }

  useEffect(() => {
    void load();
  }, []);

  async function persist(next: Presets) {
    await savePresets(saved, next);
    setSaved(next);
  }

  function saveNew() {
    if (!loaded || running.current) return;
    push(
      <SaveForm
        names={Object.keys(saved)}
        save={(name) =>
          run("Saving layout", async () => {
            const layout = await capture();
            await persist(
              Object.fromEntries([...Object.entries(saved), [name, layout]]),
            );
          })
        }
      />,
    );
  }

  async function update(name: string) {
    await run("Updating preset", async () => {
      if (
        !(await confirmAlert({
          title: `Replace “${name}” with the current layout?`,
          primaryAction: {
            title: "Replace",
            style: Alert.ActionStyle.Destructive,
          },
        }))
      )
        return false;
      const layout = await capture();
      await persist(
        Object.fromEntries(
          Object.entries(saved).map(([key, value]) => [
            key,
            key === name ? layout : value,
          ]),
        ),
      );
    });
  }

  async function remove(name: string) {
    await run("Deleting preset", async () => {
      if (
        !(await confirmAlert({
          title: `Delete “${name}”?`,
          primaryAction: {
            title: "Delete",
            style: Alert.ActionStyle.Destructive,
          },
        }))
      )
        return false;
      await persist(
        Object.fromEntries(
          Object.entries(saved).filter(([key]) => key !== name),
        ),
      );
    });
  }

  function items(presets: Presets) {
    return Object.entries(presets)
      .sort(([a], [b]) => a.localeCompare(b))
      .map(([name, layout]) => (
        <List.Item
          key={name}
          title={name}
          icon={Icon.AppWindow}
          accessories={[{ text: `${layout.length} windows` }]}
          keywords={layout.map((entry) => entry.app)}
          actions={
            <ActionPanel>
              <Action
                title="Apply Preset"
                icon={Icon.Play}
                onAction={() =>
                  run(`Applying ${name}`, async () => {
                    const latest = await loadPresets();
                    setSaved(latest);
                    if (!Object.hasOwn(latest, name))
                      throw new Error(`Preset “${name}” no longer exists`);
                    await apply(latest[name]);
                  })
                }
              />
              <Action
                title="Reload Presets"
                icon={Icon.ArrowClockwise}
                onAction={load}
                shortcut={{ modifiers: ["cmd"], key: "r" }}
              />
              <Action
                title="Save Current Layout"
                icon={Icon.Plus}
                onAction={saveNew}
                shortcut={{ modifiers: ["cmd"], key: "s" }}
              />
              <Action
                title="Replace with Current Layout"
                icon={Icon.ArrowClockwise}
                onAction={() => update(name)}
              />
              <Action
                title="Delete Preset"
                icon={Icon.Trash}
                style={Action.Style.Destructive}
                onAction={() => remove(name)}
              />
            </ActionPanel>
          }
        />
      ));
  }

  return (
    <List isLoading={busy} searchBarPlaceholder="Search presets">
      <List.Item
        title={loaded ? "Save Current Layout" : "Reload Presets"}
        icon={loaded ? Icon.Plus : Icon.ArrowClockwise}
        actions={
          <ActionPanel>
            <Action
              title={loaded ? "Save Current Layout" : "Reload Presets"}
              onAction={loaded ? saveNew : load}
            />
            {loaded && (
              <Action
                title="Reload Presets"
                icon={Icon.ArrowClockwise}
                onAction={load}
                shortcut={{ modifiers: ["cmd"], key: "r" }}
              />
            )}
          </ActionPanel>
        }
      />
      {items(saved)}
    </List>
  );
}
