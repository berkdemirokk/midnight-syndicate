/** A screen arrives out of the control that was touched. CSS transitions, so a second touch turns it round from wherever it is. */
let x = 0, y = 0;
addEventListener('pointerdown', e => { x = e.clientX; y = e.clientY; }, true);
addEventListener('touchstart', () => undefined, { passive: true }); // WebKit only shows :active when something listens for touches
export const arrive = (el: HTMLElement): void => {
  el.classList.add('from'); void el.offsetWidth; // measured and painted once from the start state
  const b = el.getBoundingClientRect(); el.style.transformOrigin = x || y ? `${x - b.left}px ${y - b.top}px` : ''; el.classList.remove('from');
};
export const show = (d: HTMLDialogElement): void => { d.showModal(); arrive(d); };
