import { Controller, Get } from '@nestjs/common';
import { ApiOkResponse, ApiOperation, ApiProperty, ApiTags } from '@nestjs/swagger';
import { Public } from '../../common/auth/auth.decorators';
import { UsersService } from '../users/users.service';

export class DevUserDto {
  @ApiProperty() username!: string;
  @ApiProperty() displayName!: string;
}

export class DevUsersDto {
  @ApiProperty({ type: () => [DevUserDto] })
  items!: DevUserDto[];
}

/**
 * Dev-only routes (spec 13.4 "Dev only"). The module is registered only when AUTH_MODE=dev
 * and NODE_ENV is not production, so these paths do not exist on staging or prod.
 */
@ApiTags('dev')
@Controller('dev')
export class DevController {
  constructor(private readonly users: UsersService) {}

  @Get('users')
  @Public()
  @ApiOperation({
    operationId: 'devListUsers',
    summary: 'Usernames for "Sign in as a seeded user" (dev flavor, TR-AUT-02)',
  })
  @ApiOkResponse({ type: DevUsersDto })
  async listUsers(): Promise<DevUsersDto> {
    return { items: await this.users.listDevUsers() };
  }
}
