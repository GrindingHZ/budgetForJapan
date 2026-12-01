import type { CounterpartyClass } from '../rules/counterparty.js';
import type { Bucket, CategoryType } from '../rules/categories.js';
import type { Sen } from '../rules/money.js';

export type AmountSpec =
  | { kind: 'fixed'; sen: Sen }
  | { kind: 'range'; min: Sen; max: Sen }
  | { kind: 'perMonth'; sen: [Sen, Sen, Sen, Sen] };

export interface Weighted<T> {
  value: T;
  weight: number;
}

export interface Business {
  id: string;
  name: string;
  prints: string[];
  category: string;
  amount: { min: Sen; max: Sen };
  step: Sen;
  hours: [number, number];
  pay: Weighted<string>[];
  class: CounterpartyClass;
}

export type Schedule =
  | { kind: 'day'; day: number }
  | { kind: 'perMonth'; min: number; max: number; weekday: number | null; weekdays: boolean };

export type ItemSource =
  | { kind: 'business'; businessId: string }
  | { kind: 'person'; name: string; template: string }
  | { kind: 'cash'; name: string }
  | { kind: 'reload' }
  | { kind: 'atm' };

export interface Mirror {
  user: string;
  name: string;
  template: string;
  category: string;
}

export interface PersonaItem {
  /** Stable label for PRNG streams and post matching, e.g. "business:zus_coffee#4". */
  label: string;
  source: ItemSource;
  schedule: Schedule;
  amount: AmountSpec | null;
  step: Sen | null;
  /** Category refs ("food", "@client_lunches") cycled in order; [null] = uncategorised. */
  categories: (string | null)[];
  noise: Weighted<string>[];
  hidden: number;
  hours: [number, number] | null;
  templates: Weighted<string>[] | null;
  mirror: Mirror | null;
}

export interface CustomCategorySpec {
  ref: string;
  name: string;
  type: CategoryType;
  bucket: Bucket | null;
  worksLike: string | null;
  color: string;
}

export interface PostSpec {
  match: { business?: string; category?: string; person?: string };
  month: number;
  pick: 'latest' | 'largest';
  caption: string | null;
  audience: { friends: boolean; groups: string[] };
  photo: { top: string; bottom: string; disc: string } | null;
}

export interface Persona {
  username: string;
  displayName: string;
  fullName: string;
  createdDaysAgo: number;
  historyDays: number | null;
  skipCurrentMonth: boolean;
  plan: { needs: number; wants: number; savings: number };
  myAccounts: string[];
  customCategories: CustomCategorySpec[];
  items: PersonaItem[];
  posts: PostSpec[];
}

export interface GroupSpec {
  name: string;
  owner: string;
  createdDaysAgo: number;
  purpose: string;
  members: { user: string; joinedDaysAgo: number }[];
  /** Two members whose totals must be equal in the previous month (TC-LB-01). */
  tieInPreviousMonth: [string, string] | null;
}

export interface FriendsSpec {
  friendships: { a: string; b: string; sinceDaysAgo: number }[];
  requests: {
    from: string;
    to: string;
    status: 'pending' | 'declined';
    createdDaysAgo: number;
    decidedDaysAgo: number | null;
  }[];
  blocks: { blocker: string; blocked: string; createdDaysAgo: number }[];
}

export interface SeedData {
  businesses: Map<string, Business>;
  personas: Persona[];
  groups: GroupSpec[];
  friends: FriendsSpec;
}
