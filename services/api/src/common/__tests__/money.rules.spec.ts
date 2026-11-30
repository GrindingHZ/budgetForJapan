import {
  addMoney,
  compareMoney,
  fromSen,
  isMoneyString,
  isPositiveMoney,
  normalizeMoney,
  subtractMoney,
  toSen,
} from '../money/money.rules';

describe('money.rules (TR-API-01)', () => {
  it('accepts exactly two decimals only', () => {
    expect(isMoneyString('12.50')).toBe(true);
    expect(isMoneyString('0.00')).toBe(true);
    expect(isMoneyString('999999999999.99')).toBe(true);
    for (const bad of [
      '12.5',
      '12',
      '012.50',
      '-1.00',
      '1e3',
      '12.505',
      '1000000000000.00',
      12.5,
      null,
    ]) {
      expect(isMoneyString(bad)).toBe(false);
    }
  });

  it('TR-SYN-12: positive amounts only', () => {
    expect(isPositiveMoney('0.01')).toBe(true);
    expect(isPositiveMoney('0.00')).toBe(false);
    expect(isPositiveMoney('abc')).toBe(false);
  });

  it('converts to and from sen exactly', () => {
    expect(toSen('12.50')).toBe(1250n);
    expect(toSen('12.5')).toBe(1250n);
    expect(toSen('12')).toBe(1200n);
    expect(toSen('-3.10')).toBe(-310n);
    expect(fromSen(1250n)).toBe('12.50');
    expect(fromSen(-5n)).toBe('-0.05');
    expect(() => toSen('x')).toThrow();
  });

  it('adds without floating point error', () => {
    expect(addMoney('0.10', '0.20')).toBe('0.30');
    expect(addMoney()).toBe('0.00');
    expect(subtractMoney('1000.00', '1700.50')).toBe('-700.50');
  });

  it('normalises column values and refuses floats', () => {
    expect(normalizeMoney('5')).toBe('5.00');
    expect(normalizeMoney(7)).toBe('7.00');
    expect(() => normalizeMoney(1.5)).toThrow();
  });

  it('compares', () => {
    expect(compareMoney('1.00', '2.00')).toBe(-1);
    expect(compareMoney('2.00', '2.0')).toBe(0);
    expect(compareMoney('3.00', '2.99')).toBe(1);
  });
});
