import { Body, Controller, Delete, HttpCode, Param, Put } from '@nestjs/common';
import { ApiNoContentResponse, ApiOkResponse, ApiOperation, ApiTags } from '@nestjs/swagger';
import { CurrentUser } from '../../common/auth/auth.decorators';
import { ApiAuthed } from '../../common/dto/api-docs.decorators';
import { User } from '../users/entities/user.entity';
import { DeviceDto, DeviceIdParamDto, PutDeviceDto } from './dto/device.dto';
import { DevicesService } from './devices.service';

@ApiTags('devices')
@ApiAuthed()
@Controller('devices')
export class DevicesController {
  constructor(private readonly devices: DevicesService) {}

  @Put(':deviceId')
  @ApiOperation({ operationId: 'putDevice', summary: 'Register or update an FCM token' })
  @ApiOkResponse({ type: DeviceDto })
  put(
    @CurrentUser() user: User,
    @Param() p: DeviceIdParamDto,
    @Body() dto: PutDeviceDto,
  ): Promise<DeviceDto> {
    return this.devices.put(user.id, p.deviceId, dto);
  }

  @Delete(':deviceId')
  @HttpCode(204)
  @ApiOperation({ operationId: 'deleteDevice', summary: 'Remove the device on sign out' })
  @ApiNoContentResponse()
  async remove(@CurrentUser() user: User, @Param() p: DeviceIdParamDto): Promise<void> {
    await this.devices.remove(user.id, p.deviceId);
  }
}
