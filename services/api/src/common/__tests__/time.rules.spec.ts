import {
  addDays,
  addMinutes,
  addMonths,
  daysInMonth,
  isValidMonth,
  mytDateOf,
  mytDayOfMonth,
  mytMonthOf,
  mytMonthRange,
  mytWeekday,
  previousMonth,
} from '../time/time.rules';

describe('time.rules (MYT, BR-BUD-01)', () => {
  it('a payment at 23:30 UTC on 31 Oct is in November MYT', () => {
    const t = new Date('2026-10-31T16:30:00.000Z'); // 00:30 MYT 1 Nov
    expect(mytMonthOf(t)).toBe('2026-11');
    expect(mytDateOf(t)).toBe('2026-11-01');
    expect(mytDayOfMonth(t)).toBe(1);
    expect(mytMonthOf(new Date('2026-10-31T15:59:59.999Z'))).toBe('2026-10');
  });

  it('month range is MYT midnight in UTC', () => {
    expect(mytMonthRange('2026-11')).toEqual({
      start: new Date('2026-10-31T16:00:00.000Z'),
      end: new Date('2026-11-30T16:00:00.000Z'),
    });
    expect(mytMonthRange('2026-12').end).toEqual(new Date('2026-12-31T16:00:00.000Z'));
    expect(() => mytMonthRange('2026-13')).toThrow();
  });

  it('month arithmetic', () => {
    expect(previousMonth('2026-01')).toBe('2025-12');
    expect(addMonths('2026-11', 2)).toBe('2027-01');
    expect(addMonths('2026-03', -14)).toBe('2025-01');
    expect(daysInMonth('2028-02')).toBe(29);
    expect(daysInMonth('2026-02')).toBe(28);
    expect(isValidMonth('2026-11')).toBe(true);
    expect(isValidMonth('2026-1')).toBe(false);
  });

  it('weekday in MYT (weekend share, F07)', () => {
    // Saturday 00:30 MYT is still Friday in UTC.
    expect(mytWeekday(new Date('2026-11-27T16:30:00.000Z'))).toBe(6);
  });

  it('adds days and minutes', () => {
    const t = new Date('2026-11-30T00:00:00.000Z');
    expect(addDays(t, -90).toISOString()).toBe('2026-09-01T00:00:00.000Z');
    expect(addMinutes(t, 5).toISOString()).toBe('2026-11-30T00:05:00.000Z');
  });
});
