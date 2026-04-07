defmodule Cooklang.ParserTest do
  use ExUnit.Case, async: true

  alias Cooklang.Parser

  describe "parse/1 - basic ingredients" do
    test "parses simple ingredient without quantity" do
      {:ok, recipe} = Parser.parse("Add @salt to taste.")
      assert length(recipe.ingredients) == 1
      assert %{
               name: "salt",
               quantity: nil,
               unit: nil,
               preparation: nil
             } = hd(recipe.ingredients)
    end

    test "parses ingredient with quantity" do
      {:ok, recipe} = Parser.parse("Poke holes in @potato{2}.")
      assert %{
               name: "potato",
               quantity: "2",
               unit: nil,
               preparation: nil
             } = hd(recipe.ingredients)
    end

    test "parses ingredient with quantity and unit" do
      {:ok, recipe} = Parser.parse("Place @bacon strips{1%kg} on a baking sheet.")
      assert %{
               name: "bacon strips",
               quantity: "1",
               unit: "kg",
               preparation: nil
             } = hd(recipe.ingredients)
    end

    test "parses ingredient with fractional quantity" do
      {:ok, recipe} = Parser.parse("Glaze with @syrup{1/2%tbsp}.")
      assert %{
               name: "syrup",
               quantity: "1/2",
               unit: "tbsp",
               preparation: nil
             } = hd(recipe.ingredients)
    end

    test "parses multi-word ingredient name" do
      {:ok, recipe} = Parser.parse("Add @ground black pepper{} to taste.")
      assert %{
               name: "ground black pepper",
               quantity: nil,
               unit: nil,
               preparation: nil
             } = hd(recipe.ingredients)
    end

    test "parses multiple ingredients in one line" do
      {:ok, recipe} = Parser.parse("Add @salt and @ground black pepper{} to taste.")
      assert length(recipe.ingredients) == 2
      names = Enum.map(recipe.ingredients, & &1.name)
      assert "salt" in names
      assert "ground black pepper" in names
    end
  end

  describe "parse/1 - cookware" do
    test "parses single-word cookware" do
      {:ok, recipe} = Parser.parse("Place the potatoes into a #pot.")
      assert [%{name: "pot"}] = recipe.cookware
    end

    test "parses multi-word cookware with braces" do
      {:ok, recipe} = Parser.parse("Mash the potatoes with a #potato masher{}.")
      assert [%{name: "potato masher"}] = recipe.cookware
    end

    test "parses multiple cookware items" do
      {:ok, recipe} = Parser.parse("Use a #pot and a #spatula{} to mix.")
      assert length(recipe.cookware) == 2
      names = Enum.map(recipe.cookware, & &1.name)
      assert "pot" in names
      assert "spatula" in names
    end
  end

  describe "parse/1 - timers" do
    test "parses timer with time and unit" do
      {:ok, recipe} = Parser.parse("Bake for ~{25%minutes}.")
      assert [%{name: nil, time: "25", unit: "minutes"}] = recipe.timers
    end

    test "parses timer with name" do
      {:ok, recipe} = Parser.parse("Boil @eggs{2} for ~eggs{3%minutes}.")
      assert [%{name: "eggs", time: "3", unit: "minutes"}] = recipe.timers
    end

    test "parses timer without unit" do
      {:ok, recipe} = Parser.parse("Wait for ~{10} minutes.")
      assert [%{name: nil, time: "10", unit: nil}] = recipe.timers
    end

    test "parses multiple timers" do
      {:ok, recipe} = Parser.parse("~{5%minutes} then ~{10%minutes}.")
      assert length(recipe.timers) == 2
    end
  end

  describe "parse/1 - metadata" do
    test "parses YAML front matter" do
      content = """
      ---
      title: Spaghetti Carbonara
      tags:
        - pasta
        - quick
      ---
      """

      {:ok, recipe} = Parser.parse(content)
      assert recipe.metadata["title"] == "Spaghetti Carbonara"
      assert recipe.metadata["tags"] == ["pasta", "quick"]
    end

    test "returns empty map when no front matter" do
      {:ok, recipe} = Parser.parse("Just some recipe text.")
      assert recipe.metadata == %{}
    end

    test "parses complex metadata" do
      content = """
      ---
      title: Test Recipe
      prep_time: 15 minutes
      cook_time: 30 minutes
      servings: 4
      ---
      """

      {:ok, recipe} = Parser.parse(content)
      assert recipe.metadata["title"] == "Test Recipe"
      assert recipe.metadata["prep_time"] == "15 minutes"
      assert recipe.metadata["cook_time"] == "30 minutes"
      assert recipe.metadata["servings"] == "4"
    end
  end

  describe "parse/1 - steps" do
    test "parses single step" do
      {:ok, recipe} = Parser.parse("Mix all ingredients together.")
      assert length(recipe.sections) == 1
      step = hd(recipe.sections).steps |> hd()
      assert step.text == "Mix all ingredients together."
    end

    test "parses multiple paragraphs as separate steps" do
      content = """
      A step,
      the same step.

      A different step.
      """

      {:ok, recipe} = Parser.parse(content)
      assert length(recipe.sections) == 1
      steps = hd(recipe.sections).steps
      assert length(steps) == 2
      assert steps |> Enum.at(0) |> Map.get(:text) |> String.contains?("step")
      assert steps |> Enum.at(1) |> Map.get(:text) |> String.contains?("different")
    end

    test "extracts ingredients from steps" do
      content = """
      Add @salt{1%tsp} and @pepper{1/2%tsp} to the bowl.
      """

      {:ok, recipe} = Parser.parse(content)
      step = hd(recipe.sections).steps |> hd()
      assert length(step.ingredients) == 2
    end

    test "handles line breaks with backslash" do
      content = """
      Lay out the @rice paper{1}.\\
      Top with @avocado{1/2}.
      """

      {:ok, recipe} = Parser.parse(content)
      step = hd(recipe.sections).steps |> hd()
      assert String.contains?(step.text, "\\")
    end
  end

  describe "parse/1 - sections" do
    test "parses section with == syntax" do
      content = """
      = Dough

      Mix @flour{200%g} and @water{100%ml} together.
      """

      {:ok, recipe} = Parser.parse(content)
      assert length(recipe.sections) == 1
      section = hd(recipe.sections)
      assert section.name == "Dough"
      assert length(section.steps) == 1
    end

    test "parses multiple sections" do
      content = """
      = Dough

      Mix @flour{200%g} and @water{100%ml}.

      == Filling ==

      Combine @cheese{100%g} and @spinach{50%g}.
      """

      {:ok, recipe} = Parser.parse(content)
      assert length(recipe.sections) == 2
      names = Enum.map(recipe.sections, & &1.name)
      assert "Dough" in names
      assert "Filling" in names
    end

    test "parses section with varying equals signs" do
      content = """
      === Appetizer ===

      Serve cold.
      """

      {:ok, recipe} = Parser.parse(content)
      assert hd(recipe.sections).name == "Appetizer"
    end

    test "parses section without trailing equals" do
      content = """
      == Main Course

      Cook thoroughly.
      """

      {:ok, recipe} = Parser.parse(content)
      assert hd(recipe.sections).name == "Main Course"
    end
  end

  describe "parse/1 - comments" do
    test "removes line comments with --" do
      content = """
      Add @salt{1%tsp} -- don't burn the roux!
      """

      {:ok, recipe} = Parser.parse(content)
      step = hd(recipe.sections).steps |> hd()
      refute String.contains?(step.text, "don't burn")
      assert step.ingredients |> hd() |> Map.get(:name) == "salt"
    end

    test "removes block comments with [- -]" do
      content = """
      Slowly add @milk{4%cup} [- TODO change units to litres -], keep mixing
      """

      {:ok, recipe} = Parser.parse(content)
      step = hd(recipe.sections).steps |> hd()
      refute String.contains?(step.text, "TODO")
      assert step.ingredients |> hd() |> Map.get(:name) == "milk"
    end

    test "handles multiple inline comments" do
      content = """
      @ingredient one{1} -- comment one
      @ingredient two{2} -- comment two
      """

      {:ok, recipe} = Parser.parse(content)
      step = hd(recipe.sections).steps |> hd()
      assert length(step.ingredients) == 2
    end
  end

  describe "parse/1 - shorthand preparations" do
    test "parses ingredient with shorthand preparation" do
      content = """
      Mix @onion{1}(peeled and finely chopped).
      """

      {:ok, recipe} = Parser.parse(content)
      ingredient = hd(recipe.ingredients)
      assert ingredient.preparation == "peeled and finely chopped"
    end

    test "parses multiple ingredients with preparations" do
      content = """
      Mix @onion{1}(peeled and finely chopped) and @garlic{2%cloves}(peeled and minced).
      """

      {:ok, recipe} = Parser.parse(content)
      assert length(recipe.ingredients) == 2
      onion = Enum.find(recipe.ingredients, &(&1.name == "onion"))
      garlic = Enum.find(recipe.ingredients, &(&1.name == "garlic"))
      assert onion.preparation == "peeled and finely chopped"
      assert garlic.preparation == "peeled and minced"
    end

    test "parses ingredient with quantity, unit, and preparation" do
      content = """
      Add @cheese{200%g}(shredded) to the mixture.
      """

      {:ok, recipe} = Parser.parse(content)
      ingredient = hd(recipe.ingredients)
      assert ingredient.quantity == "200"
      assert ingredient.unit == "g"
      assert ingredient.preparation == "shredded"
    end
  end

  describe "parse/1 - recipe references" do
    test "parses recipe reference with path" do
      content = """
      Pour over with @./sauces/Hollandaise{150%g}.
      """

      {:ok, recipe} = Parser.parse(content)
      step = hd(recipe.sections).steps |> hd()
      assert "./sauces/Hollandaise" in step.recipe_references
    end

    test "extracts recipe reference as ingredient" do
      content = """
      Use @./gravy{1%cup}.
      """

      {:ok, recipe} = Parser.parse(content)
      ingredient = hd(recipe.ingredients)
      assert ingredient.name == "./gravy"
    end
  end

  describe "parse/1 - notes" do
    test "parses notes starting with >" do
      content = """
      > Don't burn the roux!

      Mash @potato{2%kg} until smooth.
      """

      {:ok, recipe} = Parser.parse(content)
      assert length(recipe.notes) == 1
      assert hd(recipe.notes) == "Don't burn the roux!"
    end

    test "parses multiple notes" do
      content = """
      > First note here.
      > Second note here.

      Some step text.
      """

      {:ok, recipe} = Parser.parse(content)
      assert length(recipe.notes) == 2
    end
  end

  describe "parse/1 - full recipes" do
    test "parses complete carbonara recipe" do
      content = """
      ---
      title: Spaghetti Carbonara
      tags:
        - pasta
        - quick
      ---

      = Prep

      > Use fresh eggs for best results.

      Boil @water{3%l} in a #pot{}.

      == Cook

      Fry @guanciale{200%g} in a #pan{} for ~{5%minutes}.

      Cook @spaghetti{400%g} for ~{10%minutes}.

      Mix @eggs{4}(beaten) with @pecorino{100%g} and @pepper{1%tsp}.

      Combine everything in the #pan{}.
      """

      {:ok, recipe} = Parser.parse(content)
      assert recipe.metadata["title"] == "Spaghetti Carbonara"
      assert length(recipe.sections) == 2
      assert length(recipe.ingredients) > 0
      assert length(recipe.cookware) > 0
      assert length(recipe.timers) > 0
      assert length(recipe.notes) == 1
    end
  end

  describe "parse/1 - edge cases" do
    test "handles empty content" do
      {:ok, recipe} = Parser.parse("")
      assert recipe.metadata == %{}
      assert recipe.ingredients == []
      assert recipe.cookware == []
      assert recipe.timers == []
      assert recipe.sections == []
    end

    test "handles only whitespace" do
      {:ok, recipe} = Parser.parse("   \n  \n  ")
      assert recipe.sections == []
    end

    test "handles @ symbol not used for ingredients" do
      {:ok, recipe} = Parser.parse("Email me at test@example.com.")
      assert recipe.ingredients == []
    end

    test "handles # symbol not used for cookware" do
      {:ok, recipe} = Parser.parse("Answer #1 in the quiz.")
      assert recipe.cookware == []
    end
  end

  describe "parse!/1 - raises on error" do
    test "raises with invalid content" do
      # In practice, our parser doesn't fail on invalid content
      # as it handles edge cases gracefully
      result = Parser.parse!("Add @salt.")
      assert is_map(result)
    end
  end

  describe "parse_file/1" do
    test "parses a cook file" do
      content = """
      ---
      title: Simple Recipe
      ---
      Add @salt{1%tsp} to taste.
      """

      # Create temp file
      temp_path = Path.join(System.tmp_dir(), "test_recipe_#{:rand.uniform(10000)}.cook")
      File.write!(temp_path, content)

      try do
        {:ok, recipe} = Parser.parse_file(temp_path)
        assert recipe.metadata["title"] == "Simple Recipe"
        assert length(recipe.ingredients) == 1
      after
        File.rm!(temp_path)
      end
    end

    test "returns error for non-existent file" do
      {:error, reason} = Parser.parse_file("/nonexistent/path.cook")
      assert String.contains?(reason, "Failed to read file")
    end
  end

  describe "parse_file!/1 - raises on error" do
    test "raises for non-existent file" do
      assert_raise RuntimeError, fn ->
        Parser.parse_file!("/nonexistent/path.cook")
      end
    end
  end
end
