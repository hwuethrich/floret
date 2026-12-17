// The one slider control for sketch sliders. The playground renders the same
// markup in HEEx (FloretWeb.CoreComponents.slider_control/1). The styles live
// in assets/css/slider.css.

export function sliderLabel(name) {
  const words = String(name).replaceAll("_", " ");
  return words.charAt(0).toUpperCase() + words.slice(1);
}

// Show the number in the slider's own units, with as many decimals as its step.
export function formatSliderValue(value, step) {
  const decimals = (String(step).split(".")[1] ?? "").length;
  return Number(value).toFixed(decimals);
}

export function syncSlider(input) {
  const progress = (input.valueAsNumber - input.min) / (input.max - input.min);
  input.style.setProperty("--fill", progress * 100 + "%");
  input.nextElementSibling.value = formatSliderValue(input.value, input.step);
}

export function createSlider({ name, min, max, step }, value, onChange) {
  const label = document.createElement("label");
  label.className = "floret-slider";
  const title = document.createElement("span");
  title.className = "floret-slider-name";
  title.title = name;
  title.textContent = sliderLabel(name);
  const input = document.createElement("input");
  input.className = "floret-slider-track";
  Object.assign(input, { type: "range", name, min, max, step, value });
  input.setAttribute("aria-label", sliderLabel(name));
  const output = document.createElement("output");
  output.className = "floret-slider-value";
  label.append(title, input, output);
  syncSlider(input);
  input.addEventListener("input", () => {
    syncSlider(input);
    onChange?.(input.valueAsNumber);
  });
  return label;
}
