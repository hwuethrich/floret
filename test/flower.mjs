// Independent reference reel from the handover. Never loaded by the playground.
export function flower(count = 8, every = 8) {
  const petals = Array.from({ length: count }, (_, i) => {
    const a = 2 * Math.PI * i / count, c = Math.cos(a), s = Math.sin(a);
    return ["place", [c, s, -s, c, 0, 0], ["move", 0, -45, ["draw", 0, i % 2]]];
  });
  return {
    asobi: "canvas", v: 1, fps: 60, view: [-100, -100, 200, 200],
    background: [7, 8, 18, 1], colors: [[255, 92, 125, 1], [68, 213, 255, 1]],
    gradients: [], looks: [{ fill: 0 }, { fill: 1 }], shapes: [["ellipse", 12, 38]],
    fonts: [], shared: [], code: null, error: null,
    scene: ["word", { is: "spin", every }, ["group", petals], [-84, -84, 168, 168]]
  };
}
