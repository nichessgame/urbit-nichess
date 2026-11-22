// Sets the browser tab title while a page is shown
export function useTitle(title) {
  document.title = title === 'Nichess' ? title : `${title} - Nichess`
}
