// Use the pinned asobi analyser, but own the stream here. The full player
// keeps its shared microphone open for 30 seconds after the last unmount.
export async function listen(session, draw, status) {
  const { signal } = session;
  const AudioContext = window.AudioContext || window.webkitAudioContext;
  if (!AudioContext || !navigator.mediaDevices?.getUserMedia) {
    session.abort();
    status.textContent = "Microphone unavailable. Try HTTPS or localhost.";
    return;
  }

  let context, stream, analysis, frame;
  signal.addEventListener("abort", () => {
    cancelAnimationFrame(frame);
    stream?.getTracks().forEach(track => track.stop());
    analysis?.disconnect();
    context?.close();
    draw(0);
    status.textContent = "Microphone off";
  });

  try {
    status.textContent = "Waiting for microphone permission…";
    context = new AudioContext();
    stream = await navigator.mediaDevices.getUserMedia({
      audio: { echoCancellation: false, noiseSuppression: false, autoGainControl: false }
    });
    // The browser's permission prompt can outlive the preview.
    if (signal.aborted) {
      stream.getTracks().forEach(track => track.stop());
      return;
    }
    stream.getAudioTracks()[0].onended = () => session.abort();
    const source = context.createMediaStreamSource(stream);
    analysis = window.AsobiPlayer._internals.analysis(context, source);
    await context.resume();
    if (signal.aborted) return;
    status.textContent = "Listening";
    let last = performance.now();
    function tick(now) {
      analysis.read(now, Math.min(0.1, Math.max(0.001, (now - last) / 1000)));
      last = now;
      draw(0, input => analysis[input.what ?? "volume"]);
      frame = requestAnimationFrame(tick);
    }
    frame = requestAnimationFrame(tick);
  } catch (error) {
    if (signal.aborted) return;
    session.abort();
    status.textContent = error.name === "NotAllowedError"
      ? "Microphone blocked. Check your browser permissions and try again."
      : "Couldn’t start the microphone. Check your input device and try again.";
  }
}
