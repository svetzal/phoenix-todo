defmodule TodoWeb.Layouts do
  @moduledoc """
  The HTML document (`root.html.heex`) and the frame around each LiveView.
  """
  use TodoWeb, :html

  embed_templates "layouts/*"

  @doc """
  The main region and the flash messages.

      <Layouts.app flash={@flash}>
        <h1>Content</h1>
      </Layouts.app>
  """
  attr :flash, :map, required: true
  slot :inner_block, required: true

  def app(assigns) do
    ~H"""
    <main class="todo-main">
      {render_slot(@inner_block)}
    </main>
    <.toast_group flash={@flash} />
    """
  end
end
