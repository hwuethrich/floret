defmodule PipetteWeb.CoreComponents do
  @moduledoc "Presentation components shared by the playground and guide."
  use Phoenix.Component

  attr(:name, :atom,
    required: true,
    values: [:book, :back, :copy, :examples, :chevron, :run, :reset, :preview, :expand]
  )

  def icon(assigns) do
    ~H"""
    <svg class={"icon-#{@name}"} viewBox="0 0 24 24" aria-hidden="true">
      <path :if={@name == :book} d="M12 6Q8 3 2 4v15q6-1 10 2 4-3 10-2V4q-6-1-10 2v15" />
      <path :if={@name == :back} d="M20 12H4m7-7-7 7 7 7" />
      <path :if={@name == :copy} d="M8 8h12v13H8zM15 5V3H3v13h2" />
      <path :if={@name == :chevron} d="m6 9 6 6 6-6" />
      <path :if={@name == :examples} d="M3 3h7v7H3zM14 3h7v7h-7zM3 14h7v7H3zM14 14h7v7h-7z" />
      <path
        :if={@name == :run}
        fill="currentColor"
        stroke="none"
        d="M4 4q0-3 3-1.5l14 8q2.5 1.5 0 3l-14 8Q4 23 4 20Z"
      />
      <path :if={@name == :reset} d="M3.5 10a8.6 8.6 0 1 1 1.4 7M3.5 4v6h6" />
      <path
        :if={@name == :preview}
        d="M2 12q10-16 20 0-10 16-20 0Z M15.5 12a3.5 3.5 0 1 1-7 0 3.5 3.5 0 1 1 7 0"
      />
      <path :if={@name == :expand} d="M4 9V4h5m6 0h5v5m0 6v5h-5M9 20H4v-5" />
    </svg>
    """
  end
end
