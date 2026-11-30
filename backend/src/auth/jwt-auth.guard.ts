import { Injectable } from "@nestjs/common";
import { AuthGuard } from "@nestjs/passport";

/** Put @UseGuards(JwtAuthGuard) on any route that must be logged in. */
@Injectable()
export class JwtAuthGuard extends AuthGuard("jwt") {}
