if Code.ensure_loaded?(Kino.JS) do
  defmodule ECharts.Kino do
    @moduledoc """
    Livebook integration for ECharts.

    The kino renders the chart in place and keeps a small server process, so
    the chart can be updated without re-evaluating the cell and browser
    events can be delivered to Elixir.

    ## Rendering

        ECharts.Kino.new(%{
          xAxis: %{type: "category", data: ["Mon", "Tue", "Wed"]},
          yAxis: %{type: "value"},
          series: [%{type: "line", data: [120, 200, 150]}]
        })

    Use `render/2` when you do not need to keep the kino around:

        ECharts.Kino.render(option, height: 360)

    ## Live updates

        chart = ECharts.Kino.new(option)

        for point <- stream do
          ECharts.Kino.push(chart, updated_option)
        end

    `push/2` accepts a raw option map or an `ECharts.Chart`.

    ## Events

    The chart forwards the events listed in the `:events` option (by default
    `"click"` and `"legendselectchanged"`). Subscribe the current process:

        ECharts.Kino.subscribe(chart, :chart_events)

        receive do
          {:chart_events, %{"type" => "click", "data" => data}} ->
            IO.inspect(data)
        end

    Subscribe to a single event type with `subscribe(chart, tag, :click)`, or
    subscribe another process with `subscribe(chart, pid, tag)`.

    Assets are public. Never put secrets in the option map.
    """

    use Kino.JS,
      assets_path: Path.expand("../../priv/static", __DIR__),
      entrypoint: "echarts_kino.js"

    use Kino.JS.Live

    alias ECharts.Chart

    @type kino :: Kino.JS.Live.t()

    @typedoc "The map delivered to subscribers as `{tag, payload}`."
    @type event :: ECharts.Events.payload()

    @doc """
    Builds a live kino from an ECharts option map or an `ECharts.Chart`.

    Accepts the options of `ECharts.new/2` when given an option map.
    """
    @spec new(ECharts.option() | Chart.t(), keyword()) :: kino()
    def new(option_or_chart, opts \\ []) do
      Kino.JS.Live.new(__MODULE__, coerce!(option_or_chart, opts))
    end

    @doc """
    Renders the chart immediately and returns the kino.

    This is a convenience for notebook cells where you do not need to keep a
    reference to the kino.
    """
    @spec render(ECharts.option() | Chart.t(), keyword()) :: kino()
    def render(option_or_chart, opts \\ []) do
      kino = new(option_or_chart, opts)
      Kino.render(kino)
      kino
    end

    @doc """
    Pushes a new chart to every connected client.

    Returns `:ok`. The update runs asynchronously; the chart is replaced in
    place.
    """
    @spec push(kino(), ECharts.option() | Chart.t()) :: :ok
    def push(kino, option_or_chart) do
      Kino.JS.Live.cast(kino, {:update, coerce!(option_or_chart, [])})
    end

    @doc """
    Subscribes a process to chart events.

    Without a `pid`, subscribes the calling process. `filter` is `:all`
    (default) or an event name such as `:click`.

    Messages are sent as `{tag, payload}` where `payload` is
    `%{"type" => event_name, "data" => event_data}`.
    """
    @spec subscribe(kino(), atom()) :: :ok
    def subscribe(kino, tag) when is_atom(tag) do
      Kino.JS.Live.cast(kino, {:subscribe, self(), tag, :all})
    end

    @spec subscribe(kino(), atom(), atom() | String.t()) :: :ok
    def subscribe(kino, tag, filter) when is_atom(tag) do
      Kino.JS.Live.cast(kino, {:subscribe, self(), tag, normalize_filter(filter)})
    end

    @spec subscribe(kino(), pid(), atom()) :: :ok
    def subscribe(kino, pid, tag) when is_pid(pid) and is_atom(tag) do
      Kino.JS.Live.cast(kino, {:subscribe, pid, tag, :all})
    end

    @spec subscribe(kino(), pid(), atom(), atom() | String.t()) :: :ok
    def subscribe(kino, pid, tag, filter) when is_pid(pid) and is_atom(tag) do
      Kino.JS.Live.cast(kino, {:subscribe, pid, tag, normalize_filter(filter)})
    end

    @doc false
    # Test helper: dispatch a synthetic event without a browser.
    @spec dispatch_event(kino(), map()) :: :ok
    def dispatch_event(kino, payload) when is_map(payload) do
      Kino.JS.Live.cast(kino, {:dispatch_event, payload})
    end

    @impl true
    def init(%Chart{} = chart, ctx) do
      {:ok, assign(ctx, chart: chart, subscribers: [])}
    end

    @impl true
    def handle_connect(ctx) do
      {:ok, ECharts.to_map(ctx.assigns.chart), ctx}
    end

    @impl true
    def handle_cast({:update, %Chart{} = chart}, ctx) do
      broadcast_event(ctx, "update", ECharts.to_map(chart))
      {:noreply, assign(ctx, chart: chart)}
    end

    @impl true
    def handle_cast({:subscribe, pid, tag, filter}, ctx) do
      subscribers = [{pid, tag, filter} | ctx.assigns.subscribers]
      {:noreply, assign(ctx, subscribers: subscribers)}
    end

    @impl true
    def handle_cast({:dispatch_event, payload}, ctx) do
      forward_to_subscribers(normalize_payload(payload), ctx)
      {:noreply, ctx}
    end

    @impl true
    def handle_event("echarts_event", payload, ctx) do
      forward_to_subscribers(normalize_payload(payload), ctx)
      {:noreply, ctx}
    end

    defp coerce!(%Chart{} = chart, []), do: chart

    defp coerce!(%Chart{}, opts) do
      raise ArgumentError,
            "pass either an ECharts.Chart or an option map with options, " <>
              "got a chart and: #{inspect(opts)}"
    end

    defp coerce!(option, opts) when is_map(option), do: ECharts.new(option, opts)

    defp coerce!(other, _opts) do
      raise ArgumentError,
            "expected an ECharts option map or an ECharts.Chart, got: #{inspect(other)}"
    end

    defp normalize_filter(:all), do: :all
    defp normalize_filter(filter) when is_atom(filter), do: Atom.to_string(filter)
    defp normalize_filter(filter) when is_binary(filter), do: filter

    defp normalize_filter(filter) do
      raise ArgumentError,
            "expected the event filter to be :all, an atom or a string, got: #{inspect(filter)}"
    end

    defp normalize_payload(payload) when is_binary(payload) do
      case Jason.decode(payload) do
        {:ok, decoded} when is_map(decoded) -> decoded
        _ -> %{"type" => "unknown", "data" => %{"raw" => payload}}
      end
    end

    defp normalize_payload(payload) when is_map(payload), do: payload
    defp normalize_payload(payload), do: %{"type" => "unknown", "data" => %{"raw" => payload}}

    defp forward_to_subscribers(%{"type" => event_type} = payload, ctx) do
      for {pid, tag, filter} <- ctx.assigns.subscribers,
          filter == :all or filter == event_type do
        send(pid, {tag, payload})
      end

      :ok
    end

    defp forward_to_subscribers(payload, ctx) do
      for {pid, tag, _filter} <- ctx.assigns.subscribers do
        send(pid, {tag, payload})
      end

      :ok
    end
  end
end
