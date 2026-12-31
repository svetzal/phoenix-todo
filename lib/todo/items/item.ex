defmodule Todo.Items.Item do
  @moduledoc """
  One thing to do: a title, a note if the person wrote one, and whether it is done.
  """
  use Ecto.Schema
  import Ecto.Changeset

  @title_max 200
  @note_max 500

  @type t :: %__MODULE__{
          id: integer() | nil,
          submission_id: Ecto.UUID.t() | nil,
          title: String.t() | nil,
          note: String.t() | nil,
          done: boolean(),
          inserted_at: DateTime.t() | nil,
          updated_at: DateTime.t() | nil
        }

  schema "items" do
    field :submission_id, Ecto.UUID
    field :title, :string
    field :note, :string
    field :done, :boolean, default: false

    timestamps(type: :utc_datetime)
  end

  @doc """
  Validates the title and note a person typed. Spaces around them are removed.
  Their length counts codepoints, as the database columns do.
  """
  @spec changeset(t(), map()) :: Ecto.Changeset.t()
  def changeset(item, attrs) do
    item
    |> cast(attrs, [:title, :note, :submission_id])
    |> validate_required(:submission_id)
    |> update_change(:title, &trim/1)
    |> update_change(:note, &trim/1)
    |> validate_required([:title], message: "Enter a title for the item.")
    |> validate_length(:title,
      max: @title_max,
      count: :codepoints,
      message: "Keep the title to #{@title_max} characters or fewer."
    )
    |> validate_length(:note,
      max: @note_max,
      count: :codepoints,
      message: "Keep the note to #{@note_max} characters or fewer."
    )
  end

  defp trim(nil), do: nil
  defp trim(text), do: String.trim(text)
end
