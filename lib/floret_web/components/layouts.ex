defmodule FloretWeb.Layouts do
  @moduledoc "Shared page chrome and LocalLiveView mount points."
  use FloretWeb, :html

  # History changes can make the browser revalidate the favicon while offline.
  @external_resource Path.expand("../../../assets/images/mark.svg", __DIR__)
  @mark "data:image/svg+xml;base64," <> Base.encode64(File.read!(@external_resource))

  def mark, do: @mark

  defp page_link_class do
    "flex items-center gap-1.25 rounded-control border border-[#e0e0e9] bg-white p-2 font-medium text-inherit no-underline shadow-[0_2px_4px_#21204208] hover:border-blush-dark hover:text-berry md:gap-2 md:px-3.75 md:py-2.5"
  end

  embed_templates "layouts/*", suffix: "_template"

  attr(:page, :atom, required: true, values: [:home, :guide, :playground])
  slot(:actions)
  slot(:inner_block, required: true)

  def app(assigns) do
    id = if assigns.page == :playground, do: "masthead", else: "#{assigns.page}-masthead"
    assigns |> assign(:masthead_id, id) |> app_template()
  end

  @doc """
  A hostless mount point using the LocalLiveView client hook. The server-side
  component normally creates this markup and encodes the child assigns.
  """
  attr(:id, :string, required: true)
  attr(:view, :atom, required: true)
  attr(:params, :map, default: %{})

  def local_page(assigns) do
    ~H"""
    <div
      id={"#{@id}-host"}
      phx-hook="LocalLiveView"
      phx-update="ignore"
      data-pop-view={inspect(@view)}
      data-pop-id={@id}
      data-pop-assigns={Base.encode64(:erlang.term_to_binary(@params))}
    >
      <div data-pop-root></div>
    </div>
    """
  end
end
