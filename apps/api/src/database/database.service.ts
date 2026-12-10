import {
  Injectable,
  OnModuleDestroy,
  OnModuleInit,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import {
  createPool,
  type Pool,
  type ResultSetHeader,
} from 'mysql2/promise';

@Injectable()
export class DatabaseService implements OnModuleInit, OnModuleDestroy {
  private readonly pool: Pool;

  constructor(config: ConfigService) {
    this.pool = createPool({
      host: config.get<string>('DB_HOST') ?? '127.0.0.1',
      port: Number(config.get<string>('DB_PORT') ?? '3306'),
      user: config.get<string>('DB_USER') ?? 'create_route',
      password: config.get<string>('DB_PASSWORD') ?? '',
      database: config.get<string>('DB_NAME') ?? 'create_route',
      allowPublicKeyRetrieval: config.get<string>('DB_ALLOW_PUBLIC_KEY_RETRIEVAL') === 'true',
      waitForConnections: true,
      connectionLimit: 10,
    });
  }

    async onModuleInit(): Promise<void> {
    await this.ping();
  }

  async onModuleDestroy(): Promise<void> {
    await this.pool.end();
  }

  async ping(): Promise<void> {
    await this.pool.query('SELECT 1');
  }

  async execute(
    sql: string,
    parameters: (string | number)[] = [],
  ): Promise<ResultSetHeader> {
    const [result] = await this.pool.execute<ResultSetHeader>(
      sql,
      parameters,
    );

    return result;
  }
}
