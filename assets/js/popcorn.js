// Popcorn's runtime with the allocator fix from Popcorn main (PR #933).
//
// In Popcorn 1.0.2 the BEAM takes large memory blocks from mmap and later
// unmaps parts of them. Emscripten only unmaps whole mappings, so each
// partial unmap loses the whole block. Freed process heaps then pile up
// until the tab runs out of Wasm memory, while :erlang.memory() stays flat
// (software-mansion/popcorn#959). These flags make every allocator take its
// carriers from malloc instead. Remove this file once Floret uses a Popcorn
// release that includes the fix.
import { Popcorn as Runtime, schedulers } from "../out/index.mjs";

export * from "../out/index.mjs";

const ALLOCATOR_ARGS = ["-Mummc", "0", "-Musac", "true"];

export class Popcorn extends Runtime {
  constructor(opts = {}) {
    // Passing emulatorArgs replaces Popcorn's default scheduler flags, so keep them.
    const base = opts.beam?.emulatorArgs ?? schedulers({ base: 1, dirtyCpu: 1, dirtyIo: 1 });
    super({ ...opts, beam: { ...opts.beam, emulatorArgs: [...base, ...ALLOCATOR_ARGS] } });
  }
}
