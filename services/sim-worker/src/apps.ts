// TR-SIM-01: each Fake Bank flavor uses the real application id of the app it imitates.
export const APP_PACKAGES = {
  maybank: 'com.maybank2u.life',
  tng: 'my.com.tngdigital.ewallet',
  grab: 'com.grabtaxi.passenger',
  gwallet: 'com.google.android.apps.walletnfcrel',
  generic: 'dev.fakebank.generic',
} as const;

export type AppKey = keyof typeof APP_PACKAGES;

export const APP_KEYS = Object.keys(APP_PACKAGES) as AppKey[];

export function isAppKey(value: unknown): value is AppKey {
  return typeof value === 'string' && Object.hasOwn(APP_PACKAGES, value);
}

export function packageFor(app: AppKey): string {
  return APP_PACKAGES[app];
}

const PACKAGES = new Set<string>(Object.values(APP_PACKAGES));

export function isKnownPackage(pkg: string): boolean {
  return PACKAGES.has(pkg);
}
