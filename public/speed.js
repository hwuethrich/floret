// Integrate time at the current rate so changing speed never jumps to a new angle.
export function speedSlider() {
  const control = document.createElement("label");
  control.className = "speed-control";
  control.innerHTML = `Speed <input type="range" aria-label="Speed" min="0.25" max="3" step="0.05" value="1"><span></span>`;
  const input = control.querySelector("input");
  const value = control.querySelector("span");
  let rate, previous = 0, elapsed = 0;

  function refresh() {
    rate = input.valueAsNumber;
    const progress = (rate - input.min) / (input.max - input.min);
    input.style.setProperty("--fill", progress * 100 + "%");
    input.setAttribute("aria-valuetext", rate + " times normal speed");
    value.textContent = rate + "×";
  }
  input.addEventListener("input", refresh);
  refresh();

  return {
    control,
    time(seconds) {
      elapsed += (seconds - previous) * rate;
      previous = seconds;
      return elapsed;
    }
  };
}

// Asobi prepares a new picture synchronously during update. Adapt just that
// picture's drawing clock, leaving input signals and audio on their own clocks.
export function updateWithSpeed(player, reel, stage) {
  const slider = speedSlider();
  const paint = window.AsobiPaint;
  const prepare = paint.prepare;
  try {
    paint.prepare = data => {
      const picture = prepare(data);
      const draw = picture.draw.bind(picture);
      picture.draw = (context, width, height, options) =>
        draw(context, width, height, { ...options, t: slider.time(options.t) });
      return picture;
    };
    if (player.update(reel) !== reel) throw new Error("Asobi could not display this reel.");
  } finally {
    paint.prepare = prepare;
  }
  stage.after(slider.control);
  return slider.control;
}
