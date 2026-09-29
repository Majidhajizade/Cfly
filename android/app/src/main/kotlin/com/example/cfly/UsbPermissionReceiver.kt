package com.example.cfly

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.hardware.usb.UsbManager
import android.hardware.usb.UsbAccessory
import android.util.Log

class UsbPermissionReceiver : BroadcastReceiver() {

    companion object {
        private const val TAG = "FaithControlUSB"
    }

    override fun onReceive(context: Context, intent: Intent) {

        Log.d(
            TAG,
            "RECEIVER_BROADCAST action=${intent.action}, " +
                "extras=${intent.extras?.keySet()?.joinToString(",") ?: "none"}"
        )

        if (intent.action != "com.example.cfly.USB_PERMISSION") {
            return
        }

        val granted =
            intent.getBooleanExtra(
                UsbManager.EXTRA_PERMISSION_GRANTED,
                false
            )

        val accessory =
            intent.getParcelableExtra(
                UsbManager.EXTRA_ACCESSORY,
                UsbAccessory::class.java
            )

        Log.d(
            TAG,
            "RECEIVER_PERMISSION_RESULT " +
                "granted=$granted, " +
                "accessory=${accessory?.model ?: "null"}, " +
                "manufacturer=${accessory?.manufacturer ?: "null"}"
        )
    }
}
