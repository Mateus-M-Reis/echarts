# Build the browser payloads for the visual smoke run. The generated files are
# intentionally git-ignored; CI regenerates them from ChartGallery fixtures.
out = Path.join(__DIR__, ".generated")
File.rm_rf!(out)
File.mkdir_p!(out)

Code.require_file(Path.expand("../examples/support/chart_gallery.ex", __DIR__))

manifest =
  ChartGallery.charts()
  |> Enum.with_index()
  |> Enum.map(fn {chart, index} ->
    kino = ChartGallery.kino(chart.name)
    chart_struct = :sys.get_state(kino.pid).ctx.assigns.chart
    data = ECharts.to_map(chart_struct)

    File.write!(Path.join(out, "#{index}.json"), Jason.encode!(data))

    %{
      index: index,
      name: chart.name,
      series: Enum.map(chart.option["series"], & &1["type"]),
      gl: chart.gl,
      plugins: chart.plugins
    }
  end)

File.write!(Path.join(out, "manifest.json"), Jason.encode!(manifest))
IO.puts("generated #{length(manifest)} chart payloads")
