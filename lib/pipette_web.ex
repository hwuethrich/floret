defmodule PipetteWeb do
  @moduledoc """
  Shared entry points for the browser UI. The views use LocalLiveView's
  in-browser transport and regular Phoenix HEEx components.
  """

  def live_view do
    quote do
      use LocalLiveView

      import Phoenix.LiveView, only: [push_event: 3]

      unquote(html_helpers())
    end
  end

  def live_component do
    quote do
      use Phoenix.LiveComponent

      unquote(html_helpers())
    end
  end

  def html do
    quote do
      use Phoenix.Component

      unquote(html_helpers())
    end
  end

  defp html_helpers do
    quote do
      import PipetteWeb.CoreComponents

      alias PipetteWeb.Layouts
      alias PipetteWeb.Router
    end
  end

  defmacro __using__(which) when which in [:live_view, :live_component, :html] do
    apply(__MODULE__, which, [])
  end
end
