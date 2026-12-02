if Code.ensure_loaded?(Phoenix.Component) do
  defmodule ECharts.Phoenix.Component do
    @moduledoc """
    Phoenix function components for embedding ECharts charts.

    The LiveView component renders a container with the `EChartsHook`
    LiveView hook. The hook loads the vendored bundle, renders the chart and
    keeps it responsive on resize. When the `chart` assign changes, the hook
    updates the existing chart in place.

    ## Setup

    1. Mount the asset plug in your router so the bundle is served locally:

           forward "/echarts", ECharts.Phoenix.Plug

    2. Register the hook in `assets/js/app.js`:

           import { EChartsHook } from "../../deps/echarts/priv/static/echarts_hook.js"

           let liveSocket = new LiveSocket("/live", Socket, {
             hooks: { EChartsHook }
           })

    3. Use the component in a template:

           <ECharts.Phoenix.Component.echarts
             id="sales"
             chart={@chart}
             class="h-96 w-full"
           />

       Or import the component and call it as `<.echarts ...>`.

    The hook forwards the chart events listed in the chart's `:events`
    option to the LiveView as `"echarts_event"`:

        def handle_event("echarts_event", %{"type" => type, "data" => data}, socket) do
          {:noreply, assign(socket, last_event: {type, data})}
        end

    ## Large updates

    Assigning a new chart re-renders the whole option through the DOM
    differ. For large series, use `ECharts.Phoenix.push_update/3` instead; it
    sends the chart through a LiveView event and bypasses the differ:

        socket = ECharts.Phoenix.push_update(socket, "sales", chart)

    ## Static pages

    `static_echarts/2` renders a chart in a controller-rendered template. It
    requires the asset plug as well, since the loader is served from it.
    """

    use Phoenix.Component

    alias ECharts.Chart

    attr(:chart, :any,
      required: true,
      doc: "An `ECharts.Chart` or a raw ECharts option map."
    )

    attr(:id, :string,
      required: true,
      doc: "DOM id for the chart container; must be unique per page."
    )

    attr(:class, :any, default: nil, doc: "Optional CSS classes for the container.")
    attr(:style, :string, default: nil, doc: "Optional inline styles for the container.")

    attr(:asset_base, :string,
      default: "/echarts",
      doc: "Base URL where `ECharts.Phoenix.Plug` is mounted."
    )

    attr(:rest, :global)

    @doc """
    Renders a chart in a LiveView template.

    ## Examples

        <ECharts.Phoenix.Component.echarts id="revenue" chart={@chart} />

        <ECharts.Phoenix.Component.echarts
          id="revenue"
          chart={ECharts.Express.line(data, x: "month", y: "sales")}
          class="h-96 w-full"
        />

    """
    def echarts(assigns) do
      chart = normalize!(assigns.chart)

      assigns =
        assigns
        |> assign(:payload, ECharts.to_json(chart))
        |> assign(:chart_height, chart.height)
        |> assign(:asset_version, ECharts.version())

      ~H"""
      <div
        id={@id}
        phx-hook="EChartsHook"
        data-echarts={@payload}
        data-asset-base={@asset_base}
        data-asset-version={@asset_version}
        class={@class}
        style={container_style(@style, @chart_height)}
        {@rest}
      >
      </div>
      """
    end

    @doc """
    Renders a chart as static HTML, for controller-rendered templates.

    Returns safe HTML with a container and the module that mounts every
    static container on the page. Mount `ECharts.Phoenix.Plug` in your
    router so the module and the ECharts bundle are served locally.

    The mount module scans the page on load and also observes DOM insertions,
    so charts rendered later (for example by a LiveView patch) still mount.

    ## Options

      * `:id` - DOM id, defaults to a generated one
      * `:asset_base` - base URL of the plug, defaults to `"/echarts"`

    ## Example

        # In a controller:
        render(conn, :index, chart: ECharts.Express.bar(data, x: "month", y: "sales"))

        # In the template:
        <%= ECharts.Phoenix.Component.static_echarts(@chart, id: "sales") %>

    """
    @spec static_echarts(Chart.t() | ECharts.option(), keyword()) :: Phoenix.LiveView.Rendered.t()
    def static_echarts(chart, opts \\ []) do
      chart = normalize!(chart)
      id = opts[:id] || "echarts-#{System.unique_integer([:positive])}"
      base = opts[:asset_base] || "/echarts"

      unless is_binary(id) and Regex.match?(~r/^[A-Za-z][A-Za-z0-9_-]*$/, id) do
        raise ArgumentError,
              "expected :id to be a valid DOM id (letters, digits, _ and -), got: #{inspect(id)}"
      end

      assigns = %{id: id, base: base, payload: ECharts.to_json(chart), height: chart.height}

      ~H"""
      <div
        id={@id}
        data-echarts-static
        data-echarts={@payload}
        data-asset-base={@base}
        data-asset-version={ECharts.version()}
        style={"width: 100%; height: #{@height}px"}
      >
      </div>
      <script type="module" src={"#{@base}/echarts_static.js"}></script>
      """
    end

    defp normalize!(%Chart{} = chart), do: chart

    defp normalize!(option) when is_map(option) do
      if Map.has_key?(option, :chart) or Map.has_key?(option, "chart") do
        raise ArgumentError, """
        static_echarts/2 is a function, not a Phoenix component. Call it with <%= ... %>:

            <%= ECharts.Phoenix.Component.static_echarts(@chart, id: "sales") %>
        """
      end

      unless map_size(option) > 0 do
        raise ArgumentError, "expected a non-empty ECharts option map"
      end

      ECharts.new(option)
    end

    defp normalize!(other) do
      raise ArgumentError,
            "expected an ECharts.Chart or an ECharts option map, got: #{inspect(other)}"
    end

    defp container_style(nil, height), do: "height: #{height}px;"
    defp container_style(style, height), do: "height: #{height}px; #{style}"
  end
end
