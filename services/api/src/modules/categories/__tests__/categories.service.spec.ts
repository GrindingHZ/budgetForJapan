import { CategoriesRepository } from '../categories.repository';
import { CategoriesService, DEFAULTS_SEEDED_AT } from '../categories.service';
import { Category } from '../entities/category.entity';

describe('CategoriesService', () => {
  const repo = {
    insertIfMissing: jest.fn(),
    findOne: jest.fn(),
    findForUpdate: jest.fn(),
    save: jest.fn(),
    listChangedSince: jest.fn(),
    listActive: jest.fn(),
  } as unknown as jest.Mocked<CategoriesRepository>;
  const svc = new CategoriesService(repo);
  const m = {} as never;
  beforeEach(() => jest.resetAllMocks());

  it('ensureDefaults inserts 17 epoch-dated defaults so the phone always wins', async () => {
    await svc.ensureDefaults('u1');
    const rows = repo.insertIfMissing.mock.calls[0][0];
    expect(rows).toHaveLength(17);
    expect(
      rows.every(
        (r) => r.clientUpdatedAt === DEFAULTS_SEEDED_AT && r.isDefault && r.canonicalId === r.id,
      ),
    ).toBe(true);
  });

  it('TR-SYN-12: known category of the same type', async () => {
    repo.findOne.mockResolvedValueOnce(null);
    await expect(svc.isKnownCategory('u1', 'food', 'spent')).resolves.toBe(true);
    repo.findOne.mockResolvedValueOnce(null);
    await expect(svc.isKnownCategory('u1', 'food', 'received')).resolves.toBe(false);
    repo.findOne.mockResolvedValueOnce(null);
    await expect(svc.isKnownCategory('u1', 'nope', 'spent')).resolves.toBe(false);
    repo.findOne.mockResolvedValueOnce(
      Object.assign(new Category(), { type: 'spent', deletedAt: new Date() }),
    );
    await expect(svc.isKnownCategory('u1', 'x', 'spent')).resolves.toBe(false);
    repo.findOne.mockResolvedValueOnce(
      Object.assign(new Category(), { type: 'spent', deletedAt: null }),
    );
    await expect(svc.isKnownCategory('u1', 'x', 'spent')).resolves.toBe(true);
  });

  it('canonicalIdOf', async () => {
    repo.findOne.mockResolvedValueOnce(
      Object.assign(new Category(), { id: 'c', canonicalId: 'food', deletedAt: null }),
    );
    await expect(svc.canonicalIdOf('u1', 'c')).resolves.toBe('food');
    repo.findOne.mockResolvedValueOnce(
      Object.assign(new Category(), { id: 'c', canonicalId: 'food', deletedAt: new Date() }),
    );
    await expect(svc.canonicalIdOf('u1', 'c')).resolves.toBeNull();
    repo.findOne.mockResolvedValueOnce(null);
    await expect(svc.canonicalIdOf('u1', 'groceries')).resolves.toBe('groceries');
    repo.findOne.mockResolvedValueOnce(null);
    await expect(svc.canonicalIdOf('u1', 'zzz')).resolves.toBeNull();
  });

  it('delegates reads and writes', async () => {
    await svc.findOne('u1', 'food');
    await svc.findForUpdate('u1', 'food', m);
    await svc.save(new Category(), m);
    await svc.listChangedSince('u1', '0', 10);
    await svc.listActive('u1');
    expect(repo.findOne).toHaveBeenCalled();
    expect(repo.findForUpdate).toHaveBeenCalled();
    expect(repo.save).toHaveBeenCalled();
    expect(repo.listChangedSince).toHaveBeenCalledWith('u1', '0', 10, undefined);
    expect(repo.listActive).toHaveBeenCalled();
  });
});
