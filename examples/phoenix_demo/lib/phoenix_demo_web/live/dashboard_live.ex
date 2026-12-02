defmodule PhoenixDemoWeb.DashboardLive do
  use PhoenixDemoWeb, :live_view

  @days ~w(Mon Tue Wed Thu Fri Sat Sun)

  @impl true
  def mount(_params, _session, socket) do
    {:ok,
     socket
     |> assign(:theme, :light)
     |> assign(:last_event, nil)
     |> assign(:chart, build_chart(:light))}
  end

  @impl true
  def handle_event("randomize", _params, socket) do
    {:noreply, assign(socket, :chart, build_chart(socket.assigns.theme))}
  end

  def handle_event("push_update", _params, socket) do
    chart = build_chart(socket.assigns.theme)
    {:noreply, ECharts.Phoenix.push_update(socket, "sales", chart)}
  end

  def handle_event("toggle_theme", _params, socket) do
    theme = if socket.assigns.theme == :light, do: :dark, else: :light

    {:noreply,
     socket
     |> assign(:theme, theme)
     |> assign(:chart, build_chart(theme))}
  end

  def handle_event("echarts_event", %{"type" => type, "data" => data}, socket) do
    {:noreply, assign(socket, :last_event, %{"type" => type, "data" => data})}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash}>
      <div class="mx-auto max-w-5xl space-y-6 p-6">
        <header class="flex flex-wrap items-end justify-between gap-4">
          <div class="space-y-1">
            <h1 class="text-2xl font-bold">ECharts + Phoenix LiveView</h1>
            <p class="text-sm text-slate-600">
              The chart is an
              <code class="rounded bg-slate-100 px-1 py-0.5 text-xs">ECharts.Chart</code>
              rendered by <code class="rounded bg-slate-100 px-1 py-0.5 text-xs">echarts/1</code>.
            </p>
          </div>

          <nav class="flex flex-wrap gap-2">
            <button
              id="randomize"
              phx-click="randomize"
              class="rounded-md bg-blue-600 px-3 py-2 text-sm font-medium text-white transition hover:bg-blue-500"
            >
              Randomize
            </button>
            <button
              id="push-update"
              phx-click="push_update"
              class="rounded-md bg-slate-700 px-3 py-2 text-sm font-medium text-white transition hover:bg-slate-600"
            >
              Push update
            </button>
            <button
              id="toggle-theme"
              phx-click="toggle_theme"
              class="rounded-md border border-slate-300 px-3 py-2 text-sm font-medium text-slate-700 transition hover:bg-slate-100"
            >
              Theme: {@theme}
            </button>
            <.link
              navigate="/static"
              class="rounded-md border border-slate-300 px-3 py-2 text-sm font-medium text-slate-700 transition hover:bg-slate-100"
            >
              Static page
            </.link>
          </nav>
        </header>

        <ECharts.Phoenix.Component.echarts id="sales" chart={@chart} class="w-full" />

        <section class="rounded-xl border border-slate-200 bg-slate-50 p-4">
          <h2 class="mb-2 font-semibold">Last browser event</h2>
          <p :if={is_nil(@last_event)} class="text-sm text-slate-600">
            Click a bar to see the forwarded <code>"echarts_event"</code>.
          </p>
          <pre :if={@last_event} class="overflow-auto text-xs">{inspect(@last_event, pretty: true)}</pre>
        </section>

        <section class="grid gap-4 text-sm md:grid-cols-3">
          <div class="rounded-xl border border-slate-200 p-4">
            <h3 class="mb-1 font-semibold">Randomize</h3>
            <p class="text-slate-600">
              Assigns a new chart; the hook updates the existing instance.
            </p>
          </div>
          <div class="rounded-xl border border-slate-200 p-4">
            <h3 class="mb-1 font-semibold">Push update</h3>
            <p class="text-slate-600">
              Uses <code>ECharts.Phoenix.push_update/3</code> and skips the DOM differ.
            </p>
          </div>
          <div class="rounded-xl border border-slate-200 p-4">
            <h3 class="mb-1 font-semibold">Events</h3>
            <p class="text-slate-600">
              Clicks and legend changes arrive as <code>"echarts_event"</code>.
            </p>
          </div>
        </section>
      </div>
    </Layouts.app>
    """
  end

  defp build_chart(theme) do
    data = Enum.map(@days, fn day -> %{"day" => day, "sales" => :rand.uniform(100)} end)

    ECharts.Express.bar(data,
      x: "day",
      y: "sales",
      title: "Weekly sales",
      height: 420,
      theme: theme,
      events: [:click, :legendselectchanged]
    )
  end
end
