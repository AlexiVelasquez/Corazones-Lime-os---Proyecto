import { TestBed } from '@angular/core/testing';
import { DatabaseApi, DatabaseApiError } from './database-api';
import { ACCOUNTS, Store } from './store';

describe('Seguridad de credenciales y sesiones', () => {
  const secret = 'SoloEnElFormulario123!';
  let api: { bootstrap: ReturnType<typeof vi.fn>; login: ReturnType<typeof vi.fn>; register: ReturnType<typeof vi.fn> };
  const bootstrap = (accounts: unknown[] = []) => ({ accounts, shelters: [], donations: [], needs: [], collectionPoints: [], csrfToken: 'csrf' });
  beforeEach(() => {
    // Use the DOM Storage implementation rather than Node's optional Web Storage.
    vi.stubGlobal('localStorage', window.sessionStorage);
    localStorage.clear();
    api = { bootstrap: vi.fn().mockResolvedValue(bootstrap()), login: vi.fn(), register: vi.fn() };
    TestBed.configureTestingModule({ providers: [{ provide: DatabaseApi, useValue: api }] });
  });
  afterEach(() => { localStorage.clear(); vi.unstubAllGlobals(); });

  it('elimina las claves antiguas y no restaura una sesión manipulada', async () => {
    localStorage.setItem('calidad.v1.accounts', JSON.stringify([{ ...ACCOUNTS[4], password: secret }]));
    localStorage.setItem('calidad.v1.session', JSON.stringify(ACCOUNTS[4].id));
    api.bootstrap.mockRejectedValue(new Error('Sin servidor'));
    const store = TestBed.inject(Store);
    await store.ready;
    expect(store.user).toBeUndefined();
    expect(localStorage.getItem('calidad.v1.accounts')).toBeNull();
    expect(localStorage.getItem('calidad.v1.session')).toBeNull();
  });

  it('no inicia sesión con credenciales locales si la API falla', async () => {
    const store = TestBed.inject(Store);
    await store.ready;
    api.login.mockRejectedValue(new Error('Sin conexión'));
    expect(await store.login(ACCOUNTS[0].email, secret)).toBe(false);
    expect(store.user).toBeUndefined();
    expect(store.lastLoginFailure).toBe('unavailable');
  });

  it('mantiene solo los datos públicos de una cuenta después del login', async () => {
    const store = TestBed.inject(Store);
    await store.ready;
    const account = { ...ACCOUNTS[0], password: secret, clave_hash: 'hash-no-publico' };
    api.login.mockResolvedValue({ account });
    api.bootstrap.mockResolvedValue(bootstrap([account]));
    expect(await store.login(account.email, secret)).toBe(true);
    expect(store.user).not.toHaveProperty('password');
    expect(store.user).not.toHaveProperty('clave_hash');
    expect(localStorage.getItem('calidad.v1.accounts')).toBeNull();
    expect(localStorage.getItem('calidad.v1.session')).toBeNull();
    expect(JSON.stringify(localStorage)).not.toContain(secret);
  });

  it('restaura la sesión únicamente desde el backend', async () => {
    api.bootstrap.mockResolvedValue(bootstrap([ACCOUNTS[0]]));
    const store = TestBed.inject(Store);
    await store.ready;
    expect(store.user?.id).toBe(ACCOUNTS[0].id);
  });

  it('clasifica las credenciales incorrectas y no crea sesiones', async () => {
    const store = TestBed.inject(Store);
    await store.ready;
    api.login.mockRejectedValue(new DatabaseApiError('Credenciales incorrectas', 401));
    expect(await store.login(ACCOUNTS[0].email, secret)).toBe(false);
    expect(store.lastLoginFailure).toBe('credentials');
    expect(store.user).toBeUndefined();
  });

  it('no simula un registro exitoso si el servidor falla', async () => {
    const store = TestBed.inject(Store);
    await store.ready;
    api.register.mockRejectedValue(new Error('Sin conexión'));
    const result = await store.register({ role: 'donante', name: 'Prueba', surname: 'Segura', email: 'prueba@example.com', phone: '987654321', district: 'Lima', password: secret, repeatPassword: secret, shelterName: '', ruc: '', address: '', description: '', acceptTerms: true });
    expect(result.ok).toBe(false);
    expect(store.user).toBeUndefined();
    expect(JSON.stringify(localStorage)).not.toContain(secret);
  });
});
