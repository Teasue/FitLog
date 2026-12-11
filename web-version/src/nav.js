let navigatorFn = null;
let refreshFn = null;

export function bindNav({ navigate, refresh }) {
  navigatorFn = navigate;
  refreshFn = refresh;
}

export function go(route) {
  navigatorFn?.(route);
}

export function refresh() {
  refreshFn?.();
}
