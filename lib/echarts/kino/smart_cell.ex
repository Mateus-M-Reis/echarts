if Code.ensure_loaded?(Kino.SmartCell) do
  defmodule ECharts.Kino.SmartCell do
    @moduledoc """
    No-code ECharts builder for Livebook.

    Pick a notebook variable and a chart type, choose the columns, and the
    cell generates an `ECharts.Express` call. The generated code is ordinary
    Elixir and can be copied into a code cell and edited.

    ## Data sources

      * a list of maps with string or atom keys
      * a columnar map — `%{"x" => [...], "y" => [...]}`
      * an `Explorer.DataFrame` when Explorer is available

    ## Chart types

    `line`, `bar`, `area`, `scatter`, `pie` and `candlestick`. The
    candlestick cell exposes the OHLC fields and an optional volume field.

    The cell is registered automatically when Kino is available.
    """

    use Kino.JS
    use Kino.JS.Live

    use Kino.SmartCell, name: "ECharts chart"

    @chart_types ~w(line bar area scatter pie candlestick)

    @defaults %{
      "chart_type" => "line",
      "data_variable" => "",
      "x_field" => "",
      "y_field" => "",
      "name_field" => "",
      "value_field" => "",
      "open_field" => "",
      "high_field" => "",
      "low_field" => "",
      "close_field" => "",
      "volume_field" => "",
      "title" => "",
      "height" => "420",
      "theme" => "light"
    }

    @impl true
    def init(attrs, ctx) do
      attrs = Map.merge(@defaults, Map.take(attrs || %{}, Map.keys(@defaults)))

      {:ok, assign(ctx, attrs: attrs, data_options: []), reevaluate_on_change: true}
    end

    @impl true
    def handle_connect(ctx) do
      {:ok, %{attrs: ctx.assigns.attrs, data_options: ctx.assigns.data_options}, ctx}
    end

    @impl true
    def handle_event("update", %{"field" => field, "value" => value}, ctx) do
      if Map.has_key?(@defaults, field) do
        attrs = Map.put(ctx.assigns.attrs, field, value)
        broadcast_event(ctx, "attrs", attrs)
        {:noreply, assign(ctx, attrs: attrs)}
      else
        {:noreply, ctx}
      end
    end

    @impl true
    def handle_event("update_many", %{"attrs" => updates}, ctx) when is_map(updates) do
      attrs =
        Enum.reduce(updates, ctx.assigns.attrs, fn {field, value}, acc ->
          if Map.has_key?(@defaults, field), do: Map.put(acc, field, value), else: acc
        end)

      broadcast_event(ctx, "attrs", attrs)
      {:noreply, assign(ctx, attrs: attrs)}
    end

    @impl true
    def handle_info({:scan_binding_result, data_options}, ctx) do
      broadcast_event(ctx, "data_options", data_options)
      {:noreply, assign(ctx, data_options: data_options)}
    end

    @impl true
    def scan_binding(pid, binding, _env) do
      data_options =
        for {name, value} <- binding,
            is_atom(name),
            columns = columns_for(value),
            do: %{"variable" => Atom.to_string(name), "columns" => columns}

      send(pid, {:scan_binding_result, data_options})
    end

    @impl true
    def to_attrs(ctx) do
      ctx.assigns.attrs
    end

    @impl true
    def to_source(attrs) do
      chart_type = attrs["chart_type"]
      variable = attrs["data_variable"]

      with true <- chart_type in @chart_types,
           :ok <- validate_identifier(variable),
           {:ok, fields} <- fields_for(chart_type, attrs) do
        options =
          (fields ++
             [
               title_option(attrs),
               height_option(attrs),
               theme_option(attrs)
             ])
          |> Enum.reject(&is_nil/1)

        call = "ECharts.Express.#{chart_type}(#{variable}, #{Enum.join(options, ", ")})"
        "#{call} |> ECharts.Kino.render()"
      else
        _ -> "# Select a data variable and the chart fields"
      end
    end

    # -- source generation ----------------------------------------------------

    defp fields_for("pie", attrs) do
      with {:ok, name_field} <- required(attrs, "name_field"),
           {:ok, value_field} <- required(attrs, "value_field") do
        {:ok, ["name: #{inspect(name_field)}", "value: #{inspect(value_field)}"]}
      end
    end

    defp fields_for("candlestick", attrs) do
      with {:ok, x} <- required(attrs, "x_field"),
           {:ok, open} <- required(attrs, "open_field"),
           {:ok, high} <- required(attrs, "high_field"),
           {:ok, low} <- required(attrs, "low_field"),
           {:ok, close} <- required(attrs, "close_field") do
        fields = [
          "x: #{inspect(x)}",
          "open: #{inspect(open)}",
          "high: #{inspect(high)}",
          "low: #{inspect(low)}",
          "close: #{inspect(close)}"
        ]

        fields =
          case attrs["volume_field"] do
            value when value in [nil, ""] -> fields
            volume -> fields ++ ["volume: #{inspect(volume)}"]
          end

        {:ok, fields}
      end
    end

    defp fields_for(_chart_type, attrs) do
      with {:ok, x} <- required(attrs, "x_field"),
           {:ok, y} <- required(attrs, "y_field") do
        {:ok, ["x: #{inspect(x)}", "y: #{inspect(y)}"]}
      end
    end

    defp required(attrs, field) do
      case attrs[field] do
        value when is_binary(value) and value != "" -> {:ok, value}
        _ -> :error
      end
    end

    defp title_option(%{"title" => title}) when is_binary(title) and title != "" do
      "title: #{inspect(title)}"
    end

    defp title_option(_attrs), do: nil

    defp height_option(attrs) do
      case Integer.parse(to_string(attrs["height"])) do
        {height, ""} when height > 0 -> "height: #{height}"
        _ -> nil
      end
    end

    defp theme_option(%{"theme" => "dark"}), do: "theme: :dark"
    defp theme_option(_attrs), do: nil

    defp validate_identifier(variable) when is_binary(variable) do
      if Regex.match?(~r/^[a-z_][a-zA-Z0-9_]*$/, variable) do
        :ok
      else
        :error
      end
    end

    defp validate_identifier(_variable), do: :error

    # -- data discovery -------------------------------------------------------

    @doc false
    # Public for testing: returns a list of %{"name" => ..., "type" => ...}
    # maps, or nil when the value is not tabular.
    def columns_for(data) when is_list(data) and data != [] and is_map(hd(data)) do
      data
      |> hd()
      |> Map.keys()
      |> Enum.map(&to_string/1)
      |> Enum.uniq()
      |> Enum.sort()
      |> Enum.map(&%{"name" => &1, "type" => "any"})
    end

    def columns_for(data) when is_map(data) and not is_struct(data) and map_size(data) > 0 do
      values = Map.values(data)

      if Enum.all?(values, &is_list/1) do
        data
        |> Map.keys()
        |> Enum.filter(&is_binary/1)
        |> Enum.sort()
        |> Enum.map(&%{"name" => &1, "type" => "any"})
      end
    end

    def columns_for(%{__struct__: module} = data) do
      if Code.ensure_loaded?(module) and function_exported?(module, :dtypes, 1) do
        module
        |> apply(:dtypes, [data])
        |> Enum.map(fn {name, type} -> %{"name" => to_string(name), "type" => inspect(type)} end)
        |> Enum.sort_by(& &1["name"])
      end
    rescue
      _ -> nil
    end

    def columns_for(_data), do: nil

    # -- assets ---------------------------------------------------------------

    asset "main.css" do
      ~S"""
      .ec-cell {
        --ec-bg: #ffffff;
        --ec-panel: #f8fafc;
        --ec-border: #dbe3ec;
        --ec-text: #0f172a;
        --ec-muted: #64748b;
        --ec-accent: #2563eb;
        font-family: "Inter", system-ui, -apple-system, sans-serif;
        box-sizing: border-box;
        border: 1px solid var(--ec-border);
        border-radius: 10px;
        background: var(--ec-bg);
        color: var(--ec-text);
        padding: 10px;
      }

      @media (prefers-color-scheme: dark) {
        .ec-cell {
          --ec-bg: #0f172a;
          --ec-panel: #111c2e;
          --ec-border: #24344d;
          --ec-text: #e2e8f0;
          --ec-muted: #94a3b8;
          --ec-accent: #38bdf8;
        }
      }

      .ec-cell *, .ec-cell *::before, .ec-cell *::after { box-sizing: inherit; }

      .ec-toolbar {
        display: flex;
        flex-wrap: wrap;
        gap: 10px;
        align-items: flex-end;
      }

      .ec-group {
        display: flex;
        flex-wrap: wrap;
        gap: 10px;
        align-items: flex-end;
      }

      .ec-group[hidden] { display: none; }

      .ec-field {
        display: flex;
        flex-direction: column;
        gap: 4px;
        min-width: 110px;
      }

      .ec-field.ec-grow { flex: 1 1 180px; }

      .ec-field label {
        font-size: 10px;
        font-weight: 600;
        letter-spacing: 0.06em;
        text-transform: uppercase;
        color: var(--ec-muted);
        white-space: nowrap;
      }

      .ec-field select,
      .ec-field input {
        appearance: none;
        width: 100%;
        padding: 6px 8px;
        font-size: 12px;
        font-family: inherit;
        color: var(--ec-text);
        background: var(--ec-panel);
        border: 1px solid var(--ec-border);
        border-radius: 6px;
        outline: none;
      }

      .ec-field select:focus,
      .ec-field input:focus {
        border-color: var(--ec-accent);
        box-shadow: 0 0 0 2px color-mix(in srgb, var(--ec-accent) 20%, transparent);
      }

      .ec-field input::placeholder { color: var(--ec-muted); }

      .ec-divider {
        width: 1px;
        align-self: stretch;
        background: var(--ec-border);
        margin: 2px 2px;
      }

      @media (max-width: 640px) {
        .ec-divider { display: none; }
      }
      """
    end

    asset "main.js" do
      ~S"""
      export function init(ctx, payload) {
        ctx.importCSS("main.css");

        let attrs = {...payload.attrs};
        let dataOptions = payload.data_options || [];

        ctx.root.innerHTML = `
          <div class="ec-cell">
            <div class="ec-toolbar">
              <div class="ec-field">
                <label for="ec-variable">Data</label>
                <select id="ec-variable"></select>
              </div>
              <div class="ec-field">
                <label for="ec-type">Chart</label>
                <select id="ec-type">
                  <option value="line">Line</option>
                  <option value="bar">Bar</option>
                  <option value="area">Area</option>
                  <option value="scatter">Scatter</option>
                  <option value="pie">Pie</option>
                  <option value="candlestick">Candlestick</option>
                </select>
              </div>
              <div class="ec-field ec-grow">
                <label for="ec-title">Title</label>
                <input id="ec-title" type="text" placeholder="Optional title" />
              </div>
              <div class="ec-divider"></div>
              <div class="ec-field" style="min-width: 84px;">
                <label for="ec-height">Height</label>
                <input id="ec-height" type="number" min="120" step="20" />
              </div>
              <div class="ec-field">
                <label for="ec-theme">Theme</label>
                <select id="ec-theme">
                  <option value="light">Light</option>
                  <option value="dark">Dark</option>
                </select>
              </div>
            </div>

            <div class="ec-toolbar" style="margin-top: 10px;">
              <div class="ec-group" data-group="cartesian">
                <div class="ec-field">
                  <label for="ec-x">X axis</label>
                  <select id="ec-x"></select>
                </div>
                <div class="ec-field">
                  <label for="ec-y">Y axis</label>
                  <select id="ec-y"></select>
                </div>
              </div>

              <div class="ec-group" data-group="pie" hidden>
                <div class="ec-field">
                  <label for="ec-name">Label</label>
                  <select id="ec-name"></select>
                </div>
                <div class="ec-field">
                  <label for="ec-value">Value</label>
                  <select id="ec-value"></select>
                </div>
              </div>

              <div class="ec-group" data-group="candlestick" hidden>
                <div class="ec-field">
                  <label for="ec-x-candle">X axis</label>
                  <select id="ec-x-candle"></select>
                </div>
                <div class="ec-field">
                  <label for="ec-open">Open</label>
                  <select id="ec-open"></select>
                </div>
                <div class="ec-field">
                  <label for="ec-high">High</label>
                  <select id="ec-high"></select>
                </div>
                <div class="ec-field">
                  <label for="ec-low">Low</label>
                  <select id="ec-low"></select>
                </div>
                <div class="ec-field">
                  <label for="ec-close">Close</label>
                  <select id="ec-close"></select>
                </div>
                <div class="ec-field">
                  <label for="ec-volume">Volume</label>
                  <select id="ec-volume"></select>
                </div>
              </div>
            </div>
          </div>
        `;

        const el = id => ctx.root.querySelector(id);
        const fields = {
          variable: el("#ec-variable"),
          type: el("#ec-type"),
          title: el("#ec-title"),
          height: el("#ec-height"),
          theme: el("#ec-theme"),
          x: el("#ec-x"),
          y: el("#ec-y"),
          name: el("#ec-name"),
          value: el("#ec-value"),
          xCandle: el("#ec-x-candle"),
          open: el("#ec-open"),
          high: el("#ec-high"),
          low: el("#ec-low"),
          close: el("#ec-close"),
          volume: el("#ec-volume")
        };

        function push(field, value) {
          attrs[field] = value;
          ctx.pushEvent("update", {field, value});
        }

        function columnsFor(variable) {
          const option = dataOptions.find(item => item.variable === variable);
          return option ? option.columns.map(column => column.name) : [];
        }

        function fillSelect(select, columns, selected) {
          const previous = selected !== undefined ? selected : select.value;
          select.innerHTML = "";

          if (columns.length === 0) {
            const option = document.createElement("option");
            option.value = "";
            option.textContent = "Select data first";
            select.appendChild(option);
            return;
          }

          for (const column of columns) {
            const option = document.createElement("option");
            option.value = column;
            option.textContent = column;
            select.appendChild(option);
          }

          if (columns.includes(previous)) select.value = previous;
        }

        function fillFields() {
          const columns = columnsFor(attrs.data_variable || "");

          fillSelect(fields.x, columns, attrs.x_field);
          fillSelect(fields.y, columns, attrs.y_field);
          fillSelect(fields.name, columns, attrs.name_field);
          fillSelect(fields.value, columns, attrs.value_field);
          fillSelect(fields.xCandle, columns, attrs.x_field);
          fillSelect(fields.open, columns, attrs.open_field);
          fillSelect(fields.high, columns, attrs.high_field);
          fillSelect(fields.low, columns, attrs.low_field);
          fillSelect(fields.close, columns, attrs.close_field);
          fillSelect(fields.volume, columns, attrs.volume_field);

          if (!columns.includes(attrs.x_field)) attrs.x_field = fields.x.value;
          if (!columns.includes(attrs.y_field)) attrs.y_field = fields.y.value;
          if (!columns.includes(attrs.name_field)) attrs.name_field = fields.name.value;
          if (!columns.includes(attrs.value_field)) attrs.value_field = fields.value.value;
          if (!columns.includes(attrs.x_field)) attrs.x_field = fields.xCandle.value;
          if (!columns.includes(attrs.open_field)) attrs.open_field = fields.open.value;
          if (!columns.includes(attrs.high_field)) attrs.high_field = fields.high.value;
          if (!columns.includes(attrs.low_field)) attrs.low_field = fields.low.value;
          if (!columns.includes(attrs.close_field)) attrs.close_field = fields.close.value;
          if (!columns.includes(attrs.volume_field)) attrs.volume_field = fields.volume.value;
        }

        function fillVariables() {
          const previous = attrs.data_variable || fields.variable.value;
          fields.variable.innerHTML = "";

          const empty = document.createElement("option");
          empty.value = "";
          empty.textContent = dataOptions.length ? "Select a variable" : "No tabular variables";
          fields.variable.appendChild(empty);

          for (const option of dataOptions) {
            const entry = document.createElement("option");
            entry.value = option.variable;
            entry.textContent = option.variable;
            fields.variable.appendChild(entry);
          }

          if (dataOptions.some(option => option.variable === previous)) {
            fields.variable.value = previous;
          }
        }

        function activeGroup() {
          const type = attrs.chart_type || "line";
          return type === "pie" ? "pie" : type === "candlestick" ? "candlestick" : "cartesian";
        }

        function syncGroups() {
          const group = activeGroup();

          for (const element of ctx.root.querySelectorAll("[data-group]")) {
            element.hidden = element.dataset.group !== group;
          }
        }

        function currentFieldValues() {
          const group = activeGroup();

          if (group === "pie") {
            return {name_field: fields.name.value, value_field: fields.value.value};
          }

          if (group === "candlestick") {
            return {
              x_field: fields.xCandle.value,
              open_field: fields.open.value,
              high_field: fields.high.value,
              low_field: fields.low.value,
              close_field: fields.close.value,
              volume_field: fields.volume.value
            };
          }

          return {x_field: fields.x.value, y_field: fields.y.value};
        }

        function sync() {
          fillVariables();
          fields.type.value = attrs.chart_type || "line";
          fields.title.value = attrs.title || "";
          fields.height.value = attrs.height || "420";
          fields.theme.value = attrs.theme || "light";
          fillFields();
          syncGroups();
        }

        function pushFields(extra) {
          fillFields();
          const updates = {...extra, ...currentFieldValues()};
          Object.assign(attrs, updates);
          ctx.pushEvent("update_many", {attrs: updates});
        }

        fields.variable.addEventListener("change", event => {
          attrs.data_variable = event.target.value;
          pushFields({data_variable: event.target.value});
        });

        fields.type.addEventListener("change", event => {
          attrs.chart_type = event.target.value;
          syncGroups();
          pushFields({chart_type: event.target.value});
        });

        fields.title.addEventListener("change", event => push("title", event.target.value));
        fields.height.addEventListener("change", event => push("height", event.target.value));
        fields.theme.addEventListener("change", event => push("theme", event.target.value));

        const bindings = {
          x: "x_field",
          y: "y_field",
          name: "name_field",
          value: "value_field",
          xCandle: "x_field",
          open: "open_field",
          high: "high_field",
          low: "low_field",
          close: "close_field",
          volume: "volume_field"
        };

        for (const [key, field] of Object.entries(bindings)) {
          fields[key].addEventListener("change", event => push(field, event.target.value));
        }

        ctx.handleEvent("attrs", next => {
          attrs = {...attrs, ...next};
          sync();
        });

        ctx.handleEvent("data_options", options => {
          dataOptions = options || [];
          fillVariables();
          fillFields();
        });

        ctx.handleSync(() => {
          if (document.activeElement && document.activeElement.dispatchEvent) {
            document.activeElement.dispatchEvent(new Event("change"));
          }
        });

        sync();
      }
      """
    end
  end
end
