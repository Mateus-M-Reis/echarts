defmodule ECharts.Data do
  @moduledoc """
  Tabular data access shared by the Express and Finance builders.

  Supported inputs:

    * a list of maps with string or atom keys
    * a columnar map of lists, such as `%{"x" => [1, 2], "y" => [3, 4]}`
    * an `Explorer.DataFrame` when Explorer is available

  Columns are matched by the key exactly as given, then by the string/atom
  counterpart. Missing columns raise `ArgumentError` with the available
  column names.
  """

  @doc """
  Normalises tabular data into a list of maps.

  Raises `ArgumentError` for unsupported values or columns of different
  lengths.
  """
  @spec rows(Enumerable.t() | map()) :: [map()]
  def rows(data) when is_list(data) do
    Enum.map(data, fn
      row when is_map(row) ->
        row

      other ->
        raise ArgumentError,
              "expected every data row to be a map, got: #{inspect(other)}"
    end)
  end

  def rows(%{__struct__: module} = data) do
    if Code.ensure_loaded?(module) and function_exported?(module, :names, 1) and
         function_exported?(module, :pull, 2) and Code.ensure_loaded?(Explorer.Series) do
      names = apply(module, :names, [data])

      columns =
        Map.new(names, fn name ->
          series = apply(module, :pull, [data, name])
          {name, apply(Explorer.Series, :to_list, [series])}
        end)

      rows(columns)
    else
      raise ArgumentError,
            "expected a list of maps, a columnar map or an Explorer.DataFrame, " <>
              "got: #{inspect(data)}"
    end
  end

  def rows(data) when is_map(data) do
    values = Map.values(data)

    cond do
      data == %{} ->
        []

      Enum.all?(values, &is_list/1) ->
        lengths = values |> Enum.map(&length/1) |> Enum.uniq()

        unless length(lengths) == 1 do
          raise ArgumentError, "expected every column to have the same length"
        end

        keys = Map.keys(data)

        values
        |> Enum.zip_with(fn column -> keys |> Enum.zip(column) |> Map.new() end)

      true ->
        raise ArgumentError,
              "expected a columnar map of lists, got: #{inspect(data)}"
    end
  end

  def rows(other) do
    raise ArgumentError,
          "expected a list of maps, a columnar map or an Explorer.DataFrame, " <>
            "got: #{inspect(other)}"
  end

  @doc """
  Fetches a column from a row, accepting string and atom spellings.

  Raises `ArgumentError` listing the available columns when the field is
  missing.
  """
  @spec field!(map(), atom() | String.t()) :: term()
  def field!(row, key) do
    cond do
      Map.has_key?(row, key) ->
        Map.fetch!(row, key)

      is_atom(key) and Map.has_key?(row, Atom.to_string(key)) ->
        Map.fetch!(row, Atom.to_string(key))

      is_binary(key) and existing_atom?(key) ->
        Map.fetch!(row, String.to_existing_atom(key))

      true ->
        raise ArgumentError,
              "column #{inspect(key)} is not present in the data row; " <>
                "available columns: #{inspect(Map.keys(row))}"
    end
  end

  @doc "Raises `ArgumentError` when any value is not a number."
  @spec ensure_numbers!([term()], term()) :: :ok
  def ensure_numbers!(values, field) do
    case Enum.find(values, &(not is_number(&1))) do
      nil ->
        :ok

      value ->
        raise ArgumentError,
              "expected every #{inspect(field)} value to be numeric, got: #{inspect(value)}"
    end
  end

  defp existing_atom?(key) do
    String.to_existing_atom(key)
    true
  rescue
    ArgumentError -> false
  end
end
