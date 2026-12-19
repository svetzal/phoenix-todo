defmodule TodoWeb.ErrorHTML do
  @moduledoc """
  Plain error pages: the status in words, such as "Not Found".
  """

  def render(template, _assigns) do
    Phoenix.Controller.status_message_from_template(template)
  end
end
