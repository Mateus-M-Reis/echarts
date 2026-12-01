defmodule ECharts.Assets do
  @moduledoc """
  The JavaScript bundles shipped with ECharts.

  Assets live in `priv/static` and are served by `ECharts.Phoenix.Plug` (for
  Phoenix applications) or imported by the Livebook kino. The Apache ECharts
  bundle is vendored so charts work offline and do not depend on a CDN.

  Only the files returned by `files/0` are servable. Use `path/1` when you
  need to read a file yourself — for example to copy the bundles into a
  custom static directory.
  """

  @dir Path.expand("../../priv/static", __DIR__)

  @echarts_version "6.1.0"
  @echarts_gl_version "2.1.0"

  @plugins %{
    "wordcloud" => "echarts-wordcloud.min.js",
    "liquidfill" => "echarts-liquidfill.min.js"
  }

  @client_files ~w(
    echarts_client.js
    echarts_kino.js
    echarts_hook.js
    echarts_static.js
  )

  @vendor_files ~w(
    echarts.min.js
    echarts-gl.min.js
    echarts-gl.LICENSE
    echarts-gl.LICENSE.txt
    echarts-wordcloud.min.js
    echarts-liquidfill.min.js
  )

  @files @client_files ++ @vendor_files

  @doc "Returns the absolute path of the bundled assets directory."
  @spec dir() :: String.t()
  def dir, do: @dir

  @doc "Returns the names of every servable asset."
  @spec files() :: [String.t()]
  def files, do: @files

  @doc "Returns true when `name` is a servable asset."
  @spec asset?(term()) :: boolean()
  def asset?(name) when is_binary(name), do: name in @files
  def asset?(_name), do: false

  @doc """
  Returns the absolute path of a servable asset.

  Raises `ArgumentError` for unknown names, which keeps path traversal out of
  the plug.
  """
  @spec path(String.t()) :: String.t()
  def path(name) do
    unless asset?(name) do
      raise ArgumentError, "unknown ECharts asset: #{inspect(name)}"
    end

    Path.join(@dir, name)
  end

  @doc "Returns the content type for a bundled asset."
  @spec mime_type(String.t()) :: String.t()
  def mime_type(name) when is_binary(name) do
    case Path.extname(name) do
      ".js" -> "text/javascript; charset=utf-8"
      ".txt" -> "text/plain; charset=utf-8"
      ".LICENSE" -> "text/plain; charset=utf-8"
      _ -> "application/octet-stream"
    end
  end

  @doc """
  Returns the file name of a plugin bundle.

  Raises `ArgumentError` for unknown plugins.
  """
  @spec plugin_file(String.t() | atom()) :: String.t()
  def plugin_file(plugin) when is_atom(plugin), do: plugin_file(Atom.to_string(plugin))

  def plugin_file(plugin) when is_binary(plugin) do
    case Map.fetch(@plugins, plugin) do
      {:ok, file} -> file
      :error -> raise ArgumentError, "unknown ECharts plugin: #{inspect(plugin)}"
    end
  end

  @doc "Returns the vendored Apache ECharts version."
  @spec echarts_version() :: String.t()
  def echarts_version, do: @echarts_version

  @doc "Returns the vendored Apache ECharts GL version."
  @spec echarts_gl_version() :: String.t()
  def echarts_gl_version, do: @echarts_gl_version

  @doc "Returns the supported plugin names."
  @spec plugins() :: [String.t()]
  def plugins, do: Map.keys(@plugins)
end
