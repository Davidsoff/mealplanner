defmodule Cooklang.Parser do
  @moduledoc """
  A parser for Cooklang recipe files.

  Parses .cook files according to https://cooklang.org/docs/spec/

  Supported syntax:
  - Ingredients: @name{quantity%unit}
  - Cookware: #name{}
  - Timers: ~{time%unit} or ~name{time%unit}
  - Sections: == name ==
  - Comments: -- and [- -]
  - Shorthand preparations: (preparation)
  - Recipe references: @./path/to/recipe{}
  """

  @type ingredient :: %{
          name: String.t(),
          quantity: String.t() | nil,
          unit: String.t() | nil,
          preparation: String.t() | nil
        }

  @type cookware :: %{
          name: String.t()
        }

  @type timer :: %{
          name: String.t() | nil,
          time: String.t(),
          unit: String.t() | nil
        }

  @type step :: %{
          text: String.t(),
          ingredients: [ingredient()],
          cookware: [cookware()],
          timers: [timer()],
          recipe_references: [String.t()]
        }

  @type section :: %{
          name: String.t() | nil,
          steps: [step()]
        }

  @type recipe :: %{
          metadata: map(),
          ingredients: [ingredient()],
          cookware: [cookware()],
          timers: [timer()],
          sections: [section()],
          notes: [String.t()]
        }

  @ingredient_pattern ~r/@((?:\./[^}\s]+|[^{}@\s]+(?:[ ][^{}@\s]+)*)(?:\{[^}]*\})?)/
  @cookware_pattern ~r/#((?:[^{}\s]+(?:[ ][^#{}\s]+)*)\{[^}]*\}|[^{}\s]+(?:[ ][^#{}\s]+)*)/
  @timer_pattern ~r/~(\w*)\{([^}]+)\}/
  @section_pattern ~r/^(={1,6})\s*(.+?)\s*(={1,6})?\s*$|^={1,6}\s*(.+?)\s*={1,6}\s*$/
  @comment_line_pattern ~r/^--/
  @comment_block_pattern ~r/\[-([\s\S]*?)-\]/
  @yaml_frontmatter_pattern ~r/^---\n([\s\S]*?)\n---/

  @doc """
  Parse a Cooklang recipe string.

  Returns a structured map containing:
  - metadata: YAML front matter as a map
  - ingredients: list of all ingredients
  - cookware: list of all cookware
  - timers: list of all timers
  - sections: list of sections with their steps
  - notes: list of notes
  """
  @spec parse(String.t()) :: {:ok, recipe()} | {:error, String.t()}
  def parse(content) when is_binary(content) do
    content
    |> preprocess()
    |> extract_yaml_frontmatter()
    |> extract_sections()
    |> build_recipe()
  end

  @doc """
  Parse a Cooklang recipe string, raising on error.
  """
  @spec parse!(String.t()) :: recipe()
  def parse!(content) when is_binary(content) do
    case parse(content) do
      {:ok, recipe} -> recipe
      {:error, reason} -> raise reason
    end
  end

  @doc """
  Parse a Cooklang recipe from a file.

  Returns a structured map containing the parsed recipe.
  """
  @spec parse_file(String.t()) :: {:ok, recipe()} | {:error, String.t()}
  def parse_file(path) do
    case File.read(path) do
      {:ok, content} -> parse(content)
      {:error, reason} -> {:error, "Failed to read file: #{inspect(reason)}"}
    end
  end

  @doc """
  Parse a Cooklang recipe from a file, raising on error.
  """
  @spec parse_file!(String.t()) :: recipe()
  def parse_file!(path) do
    case parse_file(path) do
      {:ok, recipe} -> recipe
      {:error, reason} -> raise reason
    end
  end

  defp preprocess(content) do
    content
    |> remove_inline_comments()
    |> remove_block_comments()
    |> normalize_line_breaks()
  end

  defp normalize_line_breaks(content) do
    String.replace(content, "\r\n", "\n")
  end

  defp remove_inline_comments(content) do
    content
    |> String.split("\n")
    |> Enum.map_join("\n", fn line ->
      case Regex.run(~r/^(.*?)--/, line) do
        nil -> line
        [full_match, before_comment] -> before_comment
      end
    end)
  end

  defp remove_block_comments(content) do
    Regex.replace(@comment_block_pattern, content, "")
  end

  defp extract_yaml_frontmatter(content) do
    case Regex.run(@yaml_frontmatter_pattern, content) do
      [full_match, yaml_content] ->
        metadata = parse_yaml(yaml_content)
        cleaned_content = String.replace(content, full_match, "", global: false)
        {cleaned_content, metadata}

      nil ->
        {content, %{}}
    end
  end

  defp parse_yaml(yaml_content) do
    yaml_content
    |> String.trim()
    |> String.split("\n")
    |> Enum.reduce({%{}, nil}, &parse_yaml_line/2)
    |> elem(0)
  end

  defp parse_yaml_line(line, {acc, current_key}) do
    trimmed = String.trim(line)

    cond do
      trimmed == "" ->
        {acc, nil}

      String.starts_with?(trimmed, "- ") ->
        value = String.trim(trimmed, "- ")
        list = Map.get(acc, current_key, [])
        {Map.put(acc, current_key, list ++ [value]), current_key}

      String.contains?(trimmed, ":") ->
        {key, rest} = extract_yaml_key(trimmed)
        key = String.trim(key)

        if rest == "" or rest == nil do
          {Map.put(acc, key, nil), key}
        else
          value = String.trim(rest)
          {Map.put(acc, key, value), key}
        end

      true ->
        if current_key && Map.get(acc, current_key) do
          existing = Map.get(acc, current_key)
          new_value = String.trim("#{existing} #{trimmed}")
          {Map.put(acc, current_key, new_value), current_key}
        else
          {acc, current_key}
        end
    end
  end

  defp extract_yaml_key(line) do
    case String.split(line, ":", max_parts: 2) do
      [key] -> {String.trim(key), ""}
      [key, rest] -> {String.trim(key), String.trim(rest)}
    end
  end

  defp extract_sections({content, metadata}) do
    lines = String.split(content, "\n")
    sections = parse_sections_from_lines(lines, [], nil, [])
    {metadata, sections}
  end

  defp parse_sections_from_lines([], current_section, current_step, acc) do
    sections = finalize_section(current_section, current_step, acc)
    Enum.reverse(sections)
  end

  defp parse_sections_from_lines([line | rest], current_section, current_step, acc) do
    trimmed = String.trim(line)

    cond do
      trimmed == "" ->
        if current_step != "" do
          parse_sections_from_lines(rest, current_section, current_step, acc)
        else
          parse_sections_from_lines(rest, current_section, "", acc)
        end

      match_section?(trimmed) ->
        sections = finalize_section(current_section, current_step, acc)
        section_name = extract_section_name(trimmed)
        parse_sections_from_lines(rest, %{name: section_name, steps: []}, "", sections)

      String.starts_with?(trimmed, ">") ->
        note = String.trim(String.slice(trimmed, 1..-1//1))
        sections = finalize_section(current_section, current_step, acc)
        parse_sections_from_lines(rest, nil, "", [%{type: :note, text: note} | sections])

      true ->
        step_text =
          if current_step == "" do
            trimmed
          else
            current_step <> "\n" <> trimmed
          end

        parse_sections_from_lines(rest, current_section, step_text, acc)
    end
  end

  defp match_section?(line) do
    Regex.match?(~r/^(={1,6}\s*.+?\s*={1,6}?|^={1,6}\s*.+)$/, line)
  end

  defp extract_section_name(line) do
    line
    |> String.trim()
    |> String.trim("=")
    |> String.trim()
  end

  defp finalize_section(nil, _, acc), do: acc
  defp finalize_section(%{name: name, steps: section_steps}, "", acc) do
    section = %{type: :section, name: name, steps: Enum.reverse(section_steps)}
    [section | acc]
  end
  defp finalize_section(%{name: name, steps: section_steps}, step_text, acc) do
    step = parse_step(step_text)
    new_section = %{type: :section, name: name, steps: [step | section_steps]}
    [new_section | acc]
  end

  defp parse_step(text) do
    ingredients = extract_ingredients(text)
    cookware = extract_cookware(text)
    timers = extract_timers(text)
    recipe_refs = extract_recipe_references(text)
    clean_text = clean_step_text(text, ingredients, cookware, timers)

    %{
      text: String.trim(clean_text),
      ingredients: ingredients,
      cookware: cookware,
      timers: timers,
      recipe_references: recipe_refs
    }
  end

  defp extract_ingredients(text) do
    regex = ~r/@((?:\./[^}\s]+|[^{}@\s]+(?:[ ][^{}@\s]+)*)(?:\{([^}]*)\})?)/
    ingredients = []

    regex
    |> Regex.scan(text)
    |> Enum.map(fn [full_match, name_part, quantity_part] ->
      parse_ingredient(full_match, name_part, quantity_part)
    end)
  end

  defp parse_ingredient(full_match, name_part, quantity_part) do
    name =
      cond do
        String.starts_with?(name_part, "./") -> name_part
        true -> String.trim(name_part)
      end

    {quantity, unit, preparation} = parse_quantity_unit(quantity_part || "")

    %{name: name, quantity: quantity, unit: unit, preparation: preparation}
  end

  defp parse_quantity_unit(""), do: {nil, nil, nil}

  defp parse_quantity_unit(quantity_str) do
    quantity_str
    |> String.trim()
    |> String.split(~r/\s*,\s*/)
    |> case do
      [single] -> parse_single_quantity(single)
      multiple -> parse_multiple_quantities(multiple)
    end
  end

  defp parse_single_quantity(str) do
    preparation_match = Regex.run(~r/^\((.+)\)$/, str)

    if preparation_match do
      {_, [preparation]} = preparation_match
      {nil, nil, preparation}
    else
      case String.split(str, "%") do
        [qty] -> {String.trim(qty), nil, nil}
        [qty, unit] -> {String.trim(qty), String.trim(unit), nil}
        _ -> {str, nil, nil}
      end
    end
  end

  defp parse_multiple_quantities(parts) do
    quantities = []
    units = []
    preparations = []

    Enum.each(parts, fn part ->
      part = String.trim(part)
      prep_match = Regex.run(~r/^\((.+)\)$/, part)

      if prep_match do
        {_, [prep]} = prep_match
        preparations = preparations ++ [prep]
      else
        case String.split(part, "%") do
          [qty] -> quantities = quantities ++ [String.trim(qty)]
          [qty, unit] ->
            quantities = quantities ++ [String.trim(qty)]
            units = units ++ [String.trim(unit)]
        end
      end
    end)

    qty = if length(quantities) > 0, do: Enum.join(quantities, ", "), else: nil
    unit = if length(units) > 0, do: hd(units), else: nil
    prep = if length(preparations) > 0, do: hd(preparations), else: nil

    {qty, unit, prep}
  end

  defp extract_cookware(text) do
    @cookware_pattern
    |> Regex.scan(text)
    |> Enum.map(fn [full_match, name_part] ->
      parse_cookware(full_match, name_part)
    end)
  end

  defp parse_cookware(full_match, name_part) do
    name =
      case Regex.run(~r/^([^{}]+)\{(.+)\}$/, name_part) do
        [_, cookware_name, _] -> String.trim(cookware_name)
        nil -> String.trim(name_part)
      end

    %{name: name}
  end

  defp extract_timers(text) do
    @timer_pattern
    |> Regex.scan(text)
    |> Enum.map(fn [full_match, name, time_part] ->
      {time, unit} = parse_timer_quantity(time_part)
      %{name: if(name == "", do: nil, else: name), time: time, unit: unit}
    end)
  end

  defp parse_timer_quantity(time_part) do
    case String.split(time_part, "%") do
      [time] -> {String.trim(time), nil}
      [time, unit] -> {String.trim(time), String.trim(unit)}
    end
  end

  defp extract_recipe_references(text) do
    ~r/@(\./[^}\s]+)\{[^}]*\}/
    |> Regex.scan(text)
    |> Enum.map(fn [_, path] -> path end)
  end

  defp clean_step_text(text, ingredients, cookware, timers) do
    text
    |> remove_markup_patterns(@ingredient_pattern)
    |> remove_markup_patterns(@cookware_pattern)
    |> remove_markup_patterns(@timer_pattern)
  end

  defp remove_markup_patterns(text, pattern) do
    Regex.replace(pattern, text, "")
  end

  defp build_recipe({metadata, sections}) do
    {ingredients, cookware, timers, notes, sections_with_steps} =
      sections
      |> Enum.reduce({[], [], [], [], []}, &categorize_item/2)

    %{
      metadata: metadata,
      ingredients: Enum.uniq_by(ingredients, & &1[:name]),
      cookware: Enum.uniq_by(cookware, & &1[:name]),
      timers: Enum.uniq_by(timers, &{&1[:name], &1[:time], &1[:unit]}),
      sections: Enum.reverse(sections_with_steps),
      notes: Enum.reverse(notes)
    }
  end

  defp categorize_item(%{type: :note, text: text}, {ing, cw, tm, notes, sections}) do
    {ing, cw, tm, [text | notes], sections}
  end

  defp categorize_item(%{type: :section, name: name, steps: steps}, {ing, cw, tm, notes, sections}) do
    section_ing = Enum.flat_map(steps, & &1.ingredients)
    section_cw = Enum.flat_map(steps, & &1.cookware)
    section_tm = Enum.flat_map(steps, & &1.timers)

    section = %{
      type: :section,
      name: name,
      steps: steps
    }

    {
      ing ++ section_ing,
      cw ++ section_cw,
      tm ++ section_tm,
      notes,
      [section | sections]
    }
  end
end
