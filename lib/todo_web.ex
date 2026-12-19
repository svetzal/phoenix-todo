defmodule TodoWeb do
  @moduledoc """
  The entrypoint for defining your web interface, such
  as LiveViews and components.

  This can be used in your application as:

      use TodoWeb, :live_view
      use TodoWeb, :html

  The definitions below will be executed for every LiveView,
  component, etc, so keep them short and clean, focused
  on imports, uses and aliases.

  Do NOT define functions inside the quoted expressions
  below. Instead, define additional modules and import
  those modules here.
  """

  def static_paths, do: ~w(assets favicon.svg)

  def router do
    quote do
      use Phoenix.Router, helpers: false

      import Plug.Conn
      import Phoenix.Controller
      import Phoenix.LiveView.Router
    end
  end

  def live_view do
    quote do
      use Phoenix.LiveView

      unquote(html_helpers())
    end
  end

  def html do
    quote do
      use Phoenix.Component

      import Phoenix.Controller, only: [get_csrf_token: 0]

      # Include general helpers for rendering HTML
      unquote(html_helpers())
    end
  end

  defp html_helpers do
    quote do
      # Armature's components replace Phoenix's generated core components, and
      # its link/1 replaces Phoenix.Component.link/1.
      use Armature.Components
      import Phoenix.Component, except: [link: 1]

      # Common modules used in templates
      alias Phoenix.LiveView.JS
      alias TodoWeb.Layouts

      # Routes generation with the ~p sigil
      unquote(verified_routes())
    end
  end

  def verified_routes do
    quote do
      use Phoenix.VerifiedRoutes,
        endpoint: TodoWeb.Endpoint,
        router: TodoWeb.Router,
        statics: TodoWeb.static_paths()
    end
  end

  @doc """
  When used, dispatch to the appropriate controller/live_view/etc.
  """
  defmacro __using__(which) when is_atom(which) do
    apply(__MODULE__, which, [])
  end
end
