/** A screen arrives out of the control that was touched. CSS transitions, so a second touch turns it round from wherever it is. */
let x = 0, y = 0;
addEventListener('pointerdown', e => { x = e.clientX; y = e.clientY; }, true);
addEventListener('touchstart', () => undefined, { passive: true }); // WebKit only shows :active when something listens for touches
export const arrive = (el: HTMLElement): void => {
  el.classList.add('from'); void el.offsetWidth; // measured and painted once from the start state
  const b = el.getBoundingClientRect(); el.style.transformOrigin = x || y ? `${x - b.left}px ${y - b.top}px` : ''; el.classList.remove('from');
};
export const show = (d: HTMLDialogElement): void => { d.showModal(); if (d.tabIndex === -1 && d.hasAttribute('tabindex')) d.focus(); arrive(d); }; // a full screen opens with no button ringed
/** Marks a scroller with .more while something waits past its edge, so what is cut there fades instead of ending mid-letter. */
export const edge = (el: HTMLElement, axis: 'x' | 'y' = 'y'): void => {
  const look = (): void => void el.classList.toggle('more', axis === 'x' ? el.scrollLeft + el.clientWidth < el.scrollWidth - 2 : el.scrollTop + el.clientHeight < el.scrollHeight - 2);
  el.addEventListener('scroll', look, { passive: true }); new ResizeObserver(look).observe(el); new MutationObserver(look).observe(el, { childList: true, subtree: true });
};
