defmodule Todo.Items.Item do
  @moduledoc """
  One thing to do: a title, and whether it is done.
  """
  use Ecto.Schema
  import Ecto.Changeset

  @title_max 200

  @type t :: %__MODULE__{
          id: integer() | nil,
          title: String.t() | nil,
          done: boolean(),
          inserted_at: DateTime.t() | nil,
          updated_at: DateTime.t() | nil
        }

  schema "items" do
    field :title, :string
    field :done, :boolean, default: false

    timestamps(type: :utc_datetime)
  end

  @doc """
  Validates a title a person typed. Spaces around it are removed. Its length
  counts codepoints, as the database column does.
  """
  @spec title_changeset(t(), map()) :: Ecto.Changeset.t()
  def title_changeset(item, attrs) do
    item
    |> cast(attrs, [:title])
    |> update_change(:title, &String.trim/1)
    |> validate_required([:title], message: "Enter a title for the item.")
    |> validate_length(:title,
      max: @title_max,
      count: :codepoints,
      message: "Keep the title to #{@title_max} characters or fewer."
    )
  end
end
