defmodule FloretWeb.Layouts do
  @moduledoc "Shared page chrome and LocalLiveView mount points."
  use FloretWeb, :html

  # History changes can make the browser revalidate the favicon while offline.
  @external_resource Path.expand("../../../assets/images/mark.svg", __DIR__)
  @mark "data:image/svg+xml;base64," <> Base.encode64(File.read!(@external_resource))

  def mark, do: @mark

  # release-please bumps the version in mix.exs, which recompiles every module.
  @version Mix.Project.config()[:version]

  def version, do: @version

  attr :page, :atom, required: true, values: [:home, :examples, :playground]
  slot :inner_block, required: true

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
        <span class="max-sm:hidden">Floret</span>
      </.link>
      <a
        href={"https://github.com/hwuethrich/floret/releases/tag/v#{version()}"}
        target="_blank"
        rel="noopener"
        title="Open the release notes in a new tab"
        class="version ml-1.5 self-center rounded-full border border-current/25 px-1.5 py-0.5 text-[11px] leading-none font-[560] text-muted tabular-nums no-underline hover:text-berry max-desktop:hidden tablet:ml-2.5 tablet:text-[12px]"
      >
        v{version()}
      </a>
      <nav
        class="ml-auto flex items-center gap-2.25 text-[12px] whitespace-nowrap text-[#454454] xs:text-[13px] compact:gap-3.75 tablet:gap-[clamp(18px,2.6vw,34px)] tablet:text-[14px]"
        aria-label="Floret"
      >
        <.link
          patch={Router.examples_path()}
          aria-current={if @page == :examples, do: "page"}
          class="examples-link inline-flex items-center gap-1 py-3 font-[560] text-inherit no-underline hover:text-berry aria-[current=page]:text-berry"
        >
          Examples
        </.link>
        <a
          href={Router.learn_path()}
          target="_blank"
          rel="noopener"
          title="Open Learn in a new tab"
          class="inline-flex items-center gap-1 py-3 font-[560] text-inherit no-underline hover:text-berry"
        >
          Learn <.icon name="tabler-arrow-up-right" class="size-[1.1em] max-desktop:hidden" />
        </a>
        <a
          href={Router.docs_path()}
          target="_blank"
          rel="noopener"
          aria-label="API docs"
          title="Open API docs in a new tab"
          class="inline-flex items-center gap-1 py-3 font-[560] text-inherit no-underline hover:text-berry"
        >
          <span>API<span class="max-compact:hidden"> docs</span></span>
          <.icon name="tabler-arrow-up-right" class="size-[1.1em] max-desktop:hidden" />
        </a>
        <a
          href="https://github.com/hwuethrich/floret"
          target="_blank"
          rel="noopener"
          aria-label="GitHub"
          title="Open Floret on GitHub in a new tab"
          class="inline-flex min-w-6 items-center justify-center gap-1.5 py-3 font-[560] text-inherit no-underline hover:text-berry max-xs:hidden"
        >
          <.icon name="tabler-brand-github-filled" />
          <span class="max-tablet:hidden">GitHub</span>
        </a>
        <.link
          :if={@page != :playground}
          class="launch-link inline-flex items-center gap-[.55em] rounded-full bg-forest p-2.5 font-[560] whitespace-nowrap text-white no-underline hover:bg-berry xs:px-3.5 tablet:px-5 tablet:py-3.25"
          patch={Router.playground_path()}
        >
          <span class="max-compact:hidden">Open playground</span>
          <span class="compact:hidden">Playground</span>
          <.icon class="max-desktop:hidden" name="tabler-arrow-right" />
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
