defmodule Todo.Repo.Migrations.AddNoteToItems do
  use Ecto.Migration

  def change do
    alter table(:items) do
      add :note, :string, size: 500
    end
  end
end
