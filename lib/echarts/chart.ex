defmodule ECharts.Chart do
  @moduledoc """
  A validated ECharts chart specification.

  A chart wraps a raw [ECharts option](https://echarts.apache.org/en/option.html)
  map together with the rendering options shared by every integration
  (Livebook, Phoenix LiveView and static HTML).

  Charts are immutable values. Build one with `ECharts.new/2` (or one of the
  `ECharts.Express` helpers) and pass it to the integration of your choice:

      chart = ECharts.new(%{series: [%{type: "line", data: [1, 3, 2]}]})

      ECharts.Kino.render(chart)
      # or, in a LiveView template:
      # <.echarts id="sales" chart={chart} />

  The option map is validated only at the boundaries this library owns: it
  must be a map, and the rendering options must have valid types. ECharts
  validates the option internals in the browser, so new series types work
  without a package release.
  """

  @default_height 420
  @default_renderer "canvas"
  @default_events ["click", "legendselectchanged"]
  @renderers ~w(canvas svg)
  @plugins ~w(wordcloud liquidfill)

  @type option :: map()
  @type theme :: nil | String.t() | map()
  @type t :: %__MODULE__{
          option: option(),
          height: pos_integer(),
          theme: theme(),
          renderer: String.t(),
          gl: boolean(),
          plugins: [String.t()],
          maps: map(),
          functions: map(),
          events: [String.t()],
          themes: map(),
          theme_event: String.t() | nil
        }

  defstruct option: %{},
            height: @default_height,
            theme: nil,
            renderer: @default_renderer,
            gl: false,
            plugins: [],
            maps: %{},
            functions: %{},
            events: @default_events,
            themes: %{},
            theme_event: nil

  @doc """
  Builds a chart from a raw ECharts option map.

  ## Options

    * `:height` - chart height in pixels, defaults to `420`
    * `:theme` - `:light` (the ECharts default), `:dark` (the built-in dark
      theme), a custom theme name, or a theme map. Use `ECharts.Theme.light/0`
      or `ECharts.Theme.dark/0` for a ready-made palette map
    * `:renderer` - `"canvas"` (default) or `"svg"`. SVG is useful for crisp
      screenshots and printing; canvas is faster for large series. ECharts GL
      requires canvas
    * `:gl` - set to `true` to load the bundled `echarts-gl` extension for
      `bar3D`, `scatter3D`, `line3D`, `surface`, `globe`, `map3D`, `lines3D`,
      `polygons3D`, `scatterGL`, `graphGL` and `flowGL` charts
    * `:maps` - map of `name => GeoJSON` registered before rendering, for
      `map`, `map3D`, `lines3D` and `polygons3D` charts
    * `:plugins` - bundled extensions to load: `"wordcloud"` for `wordCloud`
      series and `"liquidfill"` for `liquidFill` series
    * `:functions` - map of callback name to JavaScript source. Use
      `%{"$function" => "name"}` in the option where ECharts expects a
      function, such as a `custom` series' `renderItem`
    * `:events` - browser events forwarded by the integrations, defaults to
      `["click", "legendselectchanged"]`. Pass `:all` for every event listed
      in `ECharts.Events.all/0`, or `[]` to disable forwarding
    * `:themes` - map of theme name to theme name/map, used with
      `:theme_event` for runtime theme switching
    * `:theme_event` - DOM event name the Phoenix hook listens to. When the
      application dispatches that event with `detail.theme`, the hook looks
      the value up in `:themes` and re-renders the chart with it

  ## Examples

      ECharts.new(
        %{
          xAxis: %{type: "category", data: ["a", "b", "c"]},
          yAxis: %{type: "value"},
          series: [%{type: "bar", data: [1, 3, 2]}]
        },
        height: 300,
        theme: :dark
      )

  """
  @spec new(option(), keyword()) :: t()
  def new(option, opts \\ []) do
    unless is_map(option) do
      raise ArgumentError, "expected an ECharts option map, got: #{inspect(option)}"
    end

    opts =
      Keyword.validate!(opts,
        height: @default_height,
        theme: nil,
        renderer: @default_renderer,
        gl: false,
        plugins: [],
        maps: %{},
        functions: %{},
        events: @default_events,
        themes: %{},
        theme_event: nil
      )

    height = opts[:height]
    renderer = opts[:renderer]
    gl = opts[:gl]
    plugins = normalize_plugins(opts[:plugins])
    maps = opts[:maps]
    functions = opts[:functions]
    events = normalize_events(opts[:events])
    themes = opts[:themes]
    theme_event = opts[:theme_event]
    theme = normalize_theme(opts[:theme])

    unless is_integer(height) and height > 0 do
      raise ArgumentError, "expected :height to be a positive integer, got: #{inspect(height)}"
    end

    unless renderer in @renderers do
      raise ArgumentError,
            "expected :renderer to be one of #{inspect(@renderers)}, got: #{inspect(renderer)}"
    end

    unless is_nil(theme) or is_binary(theme) or is_map(theme) do
      raise ArgumentError,
            "expected :theme to be a string, atom or map, got: #{inspect(theme)}"
    end

    unless is_boolean(gl) do
      raise ArgumentError, "expected :gl to be a boolean, got: #{inspect(gl)}"
    end

    if gl and renderer == "svg" do
      raise ArgumentError,
            "ECharts GL requires the canvas renderer; got renderer: \"svg\" with gl: true"
    end

    unless Enum.all?(plugins, &(&1 in @plugins)) do
      raise ArgumentError,
            "expected :plugins to be a subset of #{inspect(@plugins)}, got: #{inspect(plugins)}"
    end

    validate_maps!(maps)
    validate_functions!(functions)
    validate_themes!(themes)
    validate_theme_event!(theme_event)

    %__MODULE__{
      option: option,
      height: height,
      theme: theme,
      renderer: renderer,
      gl: gl,
      plugins: plugins,
      maps: maps,
      functions: functions,
      events: events,
      themes: themes,
      theme_event: theme_event
    }
  end

  @doc """
  Returns the payload consumed by the JavaScript clients.

  The payload is a plain map, safe to send through Kino or JSON-encode for a
  Phoenix data attribute.
  """
  @spec to_map(t()) :: map()
  def to_map(%__MODULE__{} = chart) do
    %{
      option: chart.option,
      height: chart.height,
      theme: chart.theme,
      renderer: chart.renderer,
      gl: chart.gl,
      plugins: chart.plugins,
      maps: chart.maps,
      functions: chart.functions,
      events: chart.events,
      themes: chart.themes,
      theme_event: chart.theme_event,
      version: ECharts.Assets.echarts_version()
    }
  end

  @doc "Returns the payload as a JSON string."
  @spec to_json(t()) :: String.t()
  def to_json(%__MODULE__{} = chart) do
    chart |> to_map() |> Jason.encode!()
  end

  @doc """
  Merges two charts into one layered chart.

  Series are concatenated (`left` series first). Other option keys are
  deep-merged with `right` winning, so the second chart can override the
  title, tooltip, axes or grid. `:maps` and `:functions` are merged,
  `:plugins` and `:events` are unioned, and every other rendering option
  (height, theme, renderer, GL) comes from `left`.

  Both charts must use the same theme, renderer and GL mode.

  ## Example

      line = ECharts.Express.line(data, x: "month", y: "sales")
      target = ECharts.Express.line(data, x: "month", y: "target")

      ECharts.Chart.merge(line, target)
      |> ECharts.Kino.render()

  """
  @spec merge(t(), t()) :: t()
  def merge(%__MODULE__{} = left, %__MODULE__{} = right) do
    ensure_compatible!(left, right)

    %{
      left
      | option: deep_merge(left.option, right.option),
        maps: Map.merge(left.maps, right.maps),
        functions: Map.merge(left.functions, right.functions),
        plugins: Enum.uniq(left.plugins ++ right.plugins),
        events: Enum.uniq(left.events ++ right.events)
    }
  end

  defp ensure_compatible!(left, right) do
    for {field, label} <- [theme: "theme", renderer: "renderer", gl: "gl"] do
      if Map.fetch!(left, field) != Map.fetch!(right, field) do
        raise ArgumentError,
              "cannot merge charts with different #{label}: " <>
                "#{inspect(Map.fetch!(left, field))} and #{inspect(Map.fetch!(right, field))}"
      end
    end
  end

  defp deep_merge(left, right) when is_map(left) and is_map(right) do
    Map.merge(left, right, fn
      key, left_series, right_series when key in ["series", :series] ->
        List.wrap(left_series) ++ List.wrap(right_series)

      _key, left_value, right_value when is_map(left_value) and is_map(right_value) ->
        deep_merge(left_value, right_value)

      _key, _left_value, right_value ->
        right_value
    end)
  end

  @doc "Returns the raw ECharts option map."
  @spec option(t()) :: option()
  def option(%__MODULE__{option: option}), do: option

  defp validate_maps!(maps) do
    unless is_map(maps) and
             Enum.all?(maps, fn {name, geo_json} ->
               (is_binary(name) or is_atom(name)) and is_map(geo_json)
             end) do
      raise ArgumentError,
            "expected :maps to be a map of name => GeoJSON, got: #{inspect(maps)}"
    end
  end

  defp validate_themes!(themes) do
    unless is_map(themes) and
             Enum.all?(themes, fn {name, theme} ->
               (is_binary(name) or is_atom(name)) and (is_binary(theme) or is_map(theme))
             end) do
      raise ArgumentError,
            "expected :themes to be a map of name => theme name/map, got: #{inspect(themes)}"
    end
  end

  defp validate_theme_event!(theme_event) do
    unless is_nil(theme_event) or (is_binary(theme_event) and theme_event != "") do
      raise ArgumentError,
            "expected :theme_event to be nil or a non-empty event name, got: " <>
              inspect(theme_event)
    end
  end

  defp validate_functions!(functions) do
    unless is_map(functions) and
             Enum.all?(functions, fn {name, source} ->
               (is_binary(name) or is_atom(name)) and is_binary(source)
             end) do
      raise ArgumentError,
            "expected :functions to be a map of name => JavaScript source, got: " <>
              inspect(functions)
    end
  end

  defp normalize_plugins(nil), do: []

  defp normalize_plugins(plugins) when is_list(plugins) do
    plugins
    |> Enum.map(fn
      plugin when is_atom(plugin) -> Atom.to_string(plugin)
      plugin -> plugin
    end)
    |> Enum.uniq()
  end

  defp normalize_plugins(plugins) do
    raise ArgumentError, "expected :plugins to be a list, got: #{inspect(plugins)}"
  end

  defp normalize_events(:all), do: ECharts.Events.all()
  defp normalize_events(nil), do: []

  defp normalize_events(events) when is_list(events) do
    events
    |> Enum.map(fn
      event when is_atom(event) ->
        Atom.to_string(event)

      event when is_binary(event) and event != "" ->
        event

      event ->
        raise ArgumentError,
              "expected every :events entry to be an atom or a non-empty string, " <>
                "got: #{inspect(event)}"
    end)
    |> Enum.uniq()
  end

  defp normalize_events(events) do
    raise ArgumentError,
          "expected :events to be :all, a list of event names, got: #{inspect(events)}"
  end

  # `nil` is how ECharts selects its default light palette. `:light` is a
  # friendlier alias, while `:dark` maps to the built-in dark theme name.
  defp normalize_theme(nil), do: nil
  defp normalize_theme(:light), do: nil
  defp normalize_theme("light"), do: nil
  defp normalize_theme(:dark), do: "dark"
  defp normalize_theme("dark"), do: "dark"
  defp normalize_theme(theme) when is_atom(theme), do: Atom.to_string(theme)
  defp normalize_theme(theme), do: theme
end
