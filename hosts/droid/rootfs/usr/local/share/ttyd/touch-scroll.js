// A swipe scrolls programs that ask for the mouse, such as tmux (`mouse on`). Put into ttyd's
// page by ttyd-touch-scroll. xterm.js scrolls its own scrollback on a swipe, but does nothing while
// a program has the mouse; then the swipe becomes mouse-wheel events, which xterm.js sends to it.
(() => {
  // tmux scrolls 5 lines per wheel step: a step per 5 rows of finger travel keeps the text
  // under the finger.
  const LINES_PER_STEP = 5;
  let last = null;
  const mouseWanted = () => window.term?._core?.coreMouseService?.areMouseEventsActive;
  addEventListener("touchstart", (e) => {
    const t = e.touches[0];
    last = e.touches.length === 1 ? { x: t.clientX, y: t.clientY } : null;
  }, { capture: true, passive: true });
  addEventListener("touchmove", (e) => {
    if (!last || e.touches.length !== 1 || !mouseWanted()) return;
    const t = e.touches[0];
    const deltaY = (last.y - t.clientY) / LINES_PER_STEP;
    last = { x: t.clientX, y: t.clientY };
    const target = document.elementFromPoint(t.clientX, t.clientY);
    if (!deltaY || !target?.closest(".xterm")) return;
    e.preventDefault();
    target.dispatchEvent(new WheelEvent("wheel", {
      deltaY, deltaMode: WheelEvent.DOM_DELTA_PIXEL,
      clientX: t.clientX, clientY: t.clientY, bubbles: true, cancelable: true,
    }));
  }, { capture: true, passive: false });
})();
