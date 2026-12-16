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

  attr(:page, :atom, required: true, values: [:home, :playground])
  slot(:actions)
  slot(:inner_block, required: true)

  def app(assigns) do
    ~H"""
    <header
      id={masthead_id(@page)}
      class={[
        "flex items-center",
        if(@page == :home, do: "h-19 tablet:h-[clamp(84px,10vh,112px)]", else: "h-17 md:h-header")
      ]}
      phx-update="ignore"
    >
      <.link
        patch={Router.home_path()}
        class={[
          "wordmark flex items-center gap-1.5 font-serif text-[22px] leading-none font-bold tracking-[-1.3px] text-forest no-underline md:gap-2 md:text-[30px]",
          @page == :home && "max-xs:gap-1 max-xs:text-[23px] xs:max-tablet:text-[25px]"
        ]}
        aria-label="Floret home"
      >
        <img
          class={["max-md:size-7.5", @page == :home && "max-tablet:size-7.25"]}
          src={mark()}
          width="36"
          height="36"
          alt=""
        /><span class="max-[360px]:hidden">Floret</span>
      </.link>
      <span
        :if={@page != :home}
        class="ml-4.75 border-l border-[#d8d7e1] pl-4.75 text-[15px] text-muted max-md:hidden"
      >Elixir playground</span>
      <nav
        class={[
          "relative ml-auto flex items-center text-[#454454]",
          if(@page == :home,
            do:
              "gap-2.25 text-[12px] xs:text-[13px] sm:gap-3.75 tablet:gap-[clamp(18px,2.6vw,34px)] tablet:text-[14px]",
            else: "gap-3.5 text-[14px] max-sm:gap-2 max-xs:text-[13px]"
          )
        ]}
        aria-label="Floret"
      >
        {render_slot(@actions)}
        <a
          :if={@page == :home}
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
        <a
          :if={@page == :playground}
          href={Router.learn_path()}
          target="_blank"
          rel="noopener"
          title="Open Learn in a new tab"
          class={page_link_class()}
        >
          <.icon name="tabler-book" class="max-xs:hidden" /> Learn
        </a>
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
