defmodule FloretWeb.Layouts do
  @moduledoc "Shared page chrome and LocalLiveView mount points."
  use FloretWeb, :html

  # History changes can make the browser revalidate the favicon while offline.
  @external_resource Path.expand("../../../assets/images/mark.svg", __DIR__)
  @mark "data:image/svg+xml;base64," <> Base.encode64(File.read!(@external_resource))

  def mark, do: @mark

  attr(:page, :atom, required: true, values: [:home, :playground])
  slot(:inner_block, required: true)

  def app(assigns) do
    ~H"""
    <header
      id={masthead_id(@page)}
      class="flex h-19 items-center tablet:h-header"
      phx-update="ignore"
    >
      <.link
        patch={Router.home_path()}
        class="wordmark flex items-center gap-1.5 font-serif text-[23px] leading-none font-bold tracking-[-1.3px] text-forest no-underline max-xs:gap-1 xs:text-[25px] tablet:gap-2 tablet:text-[30px]"
        aria-label="Floret home"
      >
        <img class="max-tablet:size-7.25" src={mark()} width="36" height="36" alt="" />
        <span class="max-[360px]:hidden">Floret</span>
      </.link>
      <nav
        class="ml-auto flex items-center gap-2.25 text-[12px] text-[#454454] xs:text-[13px] sm:gap-3.75 tablet:gap-[clamp(18px,2.6vw,34px)] tablet:text-[14px]"
        aria-label="Floret"
      >
        <a
          href={Router.learn_path()}
          target="_blank"
          rel="noopener"
          title="Open Learn in a new tab"
          class="inline-flex items-center gap-1 py-3 font-[560] text-inherit no-underline hover:text-berry"
        >
          Learn <.icon name="tabler-arrow-up-right" class="size-[1.1em] max-sm:hidden" />
        </a>
        <a
          href={Router.docs_path()}
          target="_blank"
          rel="noopener"
          aria-label="API docs"
          title="Open API docs in a new tab"
          class="inline-flex items-center gap-1 py-3 font-[560] text-inherit no-underline hover:text-berry"
        >
          <span>API<span class="max-sm:hidden"> docs</span></span>
          <.icon name="tabler-arrow-up-right" class="size-[1.1em] max-sm:hidden" />
        </a>
        <a
          href="https://github.com/hwuethrich/floret"
          target="_blank"
          rel="noopener"
          aria-label="GitHub"
          title="Open Floret on GitHub in a new tab"
          class="inline-flex min-w-6 items-center justify-center gap-1.5 py-3 font-[560] text-inherit no-underline hover:text-berry"
        >
          <.icon name="tabler-brand-github-filled" />
          <span class="max-compact:hidden">GitHub</span>
        </a>
        <.link
          :if={@page == :home}
          class="launch-link inline-flex items-center gap-[.55em] rounded-full bg-forest p-2.5 font-[560] text-white no-underline hover:bg-berry xs:px-3.5 tablet:px-5 tablet:py-3.25"
          patch={Router.playground_path()}
        >
          Open playground <.icon class="max-tablet:hidden" name="tabler-arrow-right" />
        </.link>
      </nav>
    </header>
    {render_slot(@inner_block)}
    """
  end

  defp masthead_id(:playground), do: "masthead"
  defp masthead_id(page), do: "#{page}-masthead"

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
