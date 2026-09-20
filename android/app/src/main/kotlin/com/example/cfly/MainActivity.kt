package com.example.cfly

import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.hardware.usb.UsbManager
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray
import org.json.JSONObject

class MainActivity : FlutterActivity() {

    private val CHANNEL = "faithcontrol/usb"
    private val USB_PERMISSION = "com.example.cfly.USB_PERMISSION"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CHANNEL
        ).setMethodCallHandler { call, result ->

            when (call.method) {

                "getUsbDevices" -> {
                    try {
                        val usbManager =
                            getSystemService(Context.USB_SERVICE) as UsbManager

                        val array = JSONArray()

                        for ((_, device) in usbManager.deviceList) {
                            val obj = JSONObject()

                            obj.put("deviceName", device.deviceName)
                            obj.put("vendorId", device.vendorId)
                            obj.put("productId", device.productId)
                            obj.put(
                                "productName",
                                device.productName ?: "USB Device"
                            )
                            obj.put(
                                "manufacturerName",
                                device.manufacturerName ?: ""
                            )
                            obj.put(
                                "interfaceCount",
                                device.interfaceCount
                            )

                            array.put(obj)
                        }

                        result.success(array.toString())

                    } catch (e: Exception) {
                        result.error(
                            "USB_ERROR",
                            e.message,
                            null
                        )
                    }
                }

                "requestUsbPermission" -> {
                    try {
                        val index =
                            call.argument<Int>("index") ?: -1

                        val usbManager =
                            getSystemService(Context.USB_SERVICE)
                                as UsbManager

                        val devices =
                            usbManager.deviceList.values.toList()

                        if (index < 0 || index >= devices.size) {
                            result.error(
                                "INVALID_DEVICE",
                                "USB device not found",
                                null
                            )
                            return@setMethodCallHandler
                        }

                        val device = devices[index]

                        val intent = Intent(USB_PERMISSION)

                        val flags =
                            PendingIntent.FLAG_UPDATE_CURRENT or
                            PendingIntent.FLAG_MUTABLE

                        val permissionIntent =
                            PendingIntent.getBroadcast(
                                this,
                                0,
                                intent,
                                flags
                            )

                        usbManager.requestPermission(
                            device,
                            permissionIntent
                        )

                        result.success(
                            "درخواست دسترسی USB ارسال شد"
                        )

                    } catch (e: Exception) {
                        result.error(
                            "USB_PERMISSION_ERROR",
                            e.message,
                            null
                        )
                    }
                }

                else -> result.notImplemented()
            }
        }
    }
}
