defmodule Todo.Repo.Migrations.CreateItems do
  use Ecto.Migration

  def change do
    create table(:items) do
      add :title, :string, size: 200, null: false
      add :done, :boolean, null: false, default: false

      timestamps(type: :utc_datetime)
    end
  end
end
