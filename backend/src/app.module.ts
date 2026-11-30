import { Module } from "@nestjs/common";
import { AuthModule } from "./auth/auth.module";
import { PrismaService } from "./prisma/prisma.service";

/**
 * Root module. Feature modules plug in here.
 *
 * Planned next (each mirrors a core concept from packages/core):
 *   - TransactionsModule : CRUD + totals (uses @catetin/core ledger)
 *   - SyncModule         : delta push/pull with conflict resolution
 *   - SubscriptionsModule: background recurring-charge detection
 */
@Module({
  imports: [AuthModule],
  providers: [PrismaService],
})
export class AppModule {}
