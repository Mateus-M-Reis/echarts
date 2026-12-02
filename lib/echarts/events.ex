defmodule ECharts.Events do
  @moduledoc """
  Names of the ECharts browser events that the integrations can forward.

  Every name works with the `:events` option of `ECharts.new/2`. Pass `:all`
  to forward all of the events listed by `all/0`, or pass an explicit list to
  keep the event traffic minimal.

      chart = ECharts.new(option, events: [:click, :datazoom])
      ECharts.new(option, events: :all)

  The payload delivered to LiveView (`handle_event/3`) and to Livebook
  subscribers is a map with `"type"` (the event name) and `"data"` (a
  JSON-safe summary of the ECharts parameters). The summary keeps the fields
  that are useful for interaction — `seriesIndex`, `seriesName`, `name`,
  `dataIndex`, `data`, `value`, `percent`, `start`, `end`, `selected` — plus
  the cursor position as `"x"`/`"y"` when the browser event provides it.
  """

  @typedoc "An ECharts browser event name, such as `\"click\"`."
  @type name :: String.t()

  @typedoc "Event-specific fields; JSON-decoded maps use string keys."
  @type data :: %{optional(String.t()) => term()}

  @typedoc """
  The payload delivered to LiveView `handle_event/3` and Livebook subscribers:

      %{"type" => "click", "data" => %{"seriesName" => "sales", ...}}
  """
  @type payload :: %{String.t() => term()}

  @all ~w(
    click dblclick mousedown mousemove mouseup mouseover mouseout globalout
    contextmenu legendselectchanged legendselected legendunselected
    legendscroll datazoom datarangeselected timelinechanged
    timelineplaychanged restore dataviewchanged magictypechanged
    selectchanged highlight downplay georoam graphroam dragnode
    focusnodeadjacency unfocusnodeadjacency brush brushEnd brushselected
  )

  @doc "Returns every event name known to this library."
  @spec all() :: [String.t()]
  def all, do: @all

  @doc "Returns the default events forwarded by the integrations."
  @spec defaults() :: [String.t()]
  def defaults, do: ["click", "legendselectchanged"]
end
