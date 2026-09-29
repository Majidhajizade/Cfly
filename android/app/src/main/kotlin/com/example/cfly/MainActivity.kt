package com.example.cfly

import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.hardware.usb.UsbConstants
import android.hardware.usb.UsbDevice
import android.hardware.usb.UsbDeviceConnection
import android.hardware.usb.UsbEndpoint
import android.hardware.usb.UsbInterface
import android.hardware.usb.UsbManager
import android.os.Bundle
import android.util.Log
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray
import org.json.JSONObject
import kotlin.concurrent.thread

class MainActivity : FlutterActivity() {

    private val CHANNEL = "faithcontrol/usb"
    private val USB_PERMISSION = "com.example.cfly.USB_PERMISSION"
    private val TAG = "FaithControlUSB"

    private lateinit var usbManager: UsbManager

    private var selectedDevice: UsbDevice? = null
    private var selectedAccessory: android.hardware.usb.UsbAccessory? = null
    private var connection: UsbDeviceConnection? = null

private var accessoryConnection: android.os.ParcelFileDescriptor? = null
private var accessoryInputStream: java.io.FileInputStream? = null
private var accessoryReaderThread: Thread? = null

@Volatile
private var accessoryRxRunning = false

private var accessoryRxBytes: Long = 0
private var accessoryRxPackets: Long = 0
private var accessoryLastRxTimestamp: Long = 0

private var accessoryLastHex: String = ""
private var accessoryLastAscii: String = ""
    private var claimedInterface: UsbInterface? = null
    private var readEndpoint: UsbEndpoint? = null

    @Volatile
    private var logging = false

    private var readerThread: Thread? = null

    private val rawLog =
        java.util.concurrent.CopyOnWriteArrayList<String>()

    private val permissionReceiver =
        object : BroadcastReceiver() {

            override fun onReceive(
                context: Context,
                intent: Intent
            ) {

                usbDebug(
                    "PERMISSION_BROADCAST action=${intent.action}, " +
                    "extras=${intent.extras?.keySet()?.joinToString(",") ?: "none"}"
                )

                if (intent.action != USB_PERMISSION) {
                    return
                }

                val device =
                    intent.getParcelableExtra(
                        UsbManager.EXTRA_DEVICE,
                        UsbDevice::class.java
                    )

                val granted =
                    intent.getBooleanExtra(
                        UsbManager.EXTRA_PERMISSION_GRANTED,
                        false
                    )

                usbDebug(
                    "PERMISSION_RESULT granted=$granted, " +
                    "device=${device?.deviceName ?: "null"}"
                )

                if (granted && device != null) {
                    selectedDevice = device
                    usbDebug(
                        "USB permission granted. selectedDevice=${device.deviceName}"
                    )
                }

                val accessory =
                    intent.getParcelableExtra(
                        UsbManager.EXTRA_ACCESSORY,
                        android.hardware.usb.UsbAccessory::class.java
                    )

                if (accessory != null) {
                    usbDebug(
                        "PERMISSION_ACCESSORY_RESULT granted=$granted, " +
                        "manufacturer=${accessory.manufacturer}, " +
                        "model=${accessory.model}, " +
                        "description=${accessory.description}"
                    )

                    if (granted) {
                        selectedAccessory = accessory
                        usbDebug(
                            "USB accessory permission granted. " +
                            "selectedAccessory=${accessory.model}"
                        )
                    }
                }
            }
        }

    override fun onCreate(
        savedInstanceState: Bundle?
    ) {
        super.onCreate(savedInstanceState)

        logUsbIntent("ON_CREATE", intent)

        usbManager =
            getSystemService(
                Context.USB_SERVICE
            ) as UsbManager

        registerReceiver(
            permissionReceiver,
            IntentFilter(USB_PERMISSION),
            Context.RECEIVER_NOT_EXPORTED
        )
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)

        logUsbIntent("ON_NEW_INTENT", intent)
    }

    private fun logUsbIntent(source: String, intent: Intent?) {
        if (intent == null) {
            usbDebug("$source intent=null")
            return
        }

        usbDebug(
            "$source action=${intent.action}, " +
            "type=${intent.type}, " +
            "data=${intent.dataString}, " +
            "categories=${intent.categories}"
        )

        val device =
            intent.getParcelableExtra(
                UsbManager.EXTRA_DEVICE,
                UsbDevice::class.java
            )

        if (device != null) {
            usbDebug(
                "$source USB_DEVICE name=${device.deviceName}, " +
                "VID=${device.vendorId}, " +
                "PID=${device.productId}, " +
                "product=${device.productName}, " +
                "manufacturer=${device.manufacturerName}"
            )
        }

        val accessory =
            intent.getParcelableExtra(
                UsbManager.EXTRA_ACCESSORY,
                android.hardware.usb.UsbAccessory::class.java
            )

        if (accessory != null) {
            usbDebug(
                "$source USB_ACCESSORY manufacturer=${accessory.manufacturer}, " +
                "model=${accessory.model}, " +
                "version=${accessory.version}, " +
                "description=${accessory.description}, " +
                "uri=${accessory.uri}"
            )
        }
    }

    override fun onDestroy() {

        stopRawLogging()

        try {
            unregisterReceiver(
                permissionReceiver
            )
        } catch (_: Exception) {
        }

        super.onDestroy()
    }

    override fun configureFlutterEngine(
        flutterEngine: FlutterEngine
    ) {

        super.configureFlutterEngine(
            flutterEngine
        )

        MethodChannel(
            flutterEngine
                .dartExecutor
                .binaryMessenger,
            CHANNEL
        ).setMethodCallHandler {
                call,
                result ->

            when (call.method) {

                "getUsbDevices" -> {
                    result.success(
                        getUsbDevicesJson()
                    )
                }

                "requestUsbPermission" -> {

                    val index =
                        call.argument<Int>(
                            "index"
                        ) ?: -1

                    requestUsbPermission(
                        index,
                        result
                    )
                }

                "startAccessoryRx" -> {
                    result.success(startAccessoryRx())
                }

                "stopAccessoryRx" -> {
                    stopAccessoryRx()
                    result.success(true)
                }

                "accessoryRxDetails" -> {
                    result.success(accessoryRxDetails())
                }

                "requestUsbAccessoryPermission" -> {
                    requestUsbAccessoryPermission(result)
                }

                "getUsbDetails" -> {
                    result.success(
                        getUsbDetailsJson()
                    )
                }

                "startRawLogging" -> {

                    startRawLogging()

                    result.success(
                        true
                    )
                }

                "stopRawLogging" -> {

                    stopRawLogging()

                    result.success(
                        true
                    )
                }

                "getRawLog" -> {

                    result.success(
                        JSONArray(
                            rawLog
                        ).toString()
                    )
                }

                "clearRawLog" -> {

                    rawLog.clear()

                    result.success(
                        true
                    )
                }

                else -> {
                    result.notImplemented()
                }
            }
        }
    }


private fun startAccessoryRx(): Boolean {
    try {
        val accessories = usbManager.accessoryList

        if (accessories == null || accessories.isEmpty()) {
            usbDebug("ACCESSORY_RX failed: no USB accessory")
            return false
        }

        val accessory = accessories[0]

        usbDebug(
            "ACCESSORY_RX open requested " +
                "manufacturer=${accessory.manufacturer}, " +
                "model=${accessory.model}, " +
                "version=${accessory.version}, " +
                "permission=${usbManager.hasPermission(accessory)}"
        )

        if (!usbManager.hasPermission(accessory)) {
            usbDebug("ACCESSORY_RX failed: permission=false")
            return false
        }

        stopAccessoryRx()

        val pfd = usbManager.openAccessory(accessory)

        if (pfd == null) {
            usbDebug("ACCESSORY_RX failed: openAccessory returned null")
            return false
        }

        accessoryConnection = pfd
        accessoryInputStream =
            java.io.FileInputStream(pfd.fileDescriptor)

        accessoryRxRunning = true
        accessoryRxBytes = 0
        accessoryRxPackets = 0
        accessoryLastRxTimestamp = 0
        accessoryLastHex = ""
        accessoryLastAscii = ""

        usbDebug(
            "ACCESSORY_RX CONNECTION_OPENED " +
                "model=${accessory.model}"
        )

        accessoryReaderThread = Thread {
            val buffer = ByteArray(16384)

            while (accessoryRxRunning) {
                try {
                    val count =
                        accessoryInputStream?.read(buffer) ?: -1

                    if (count < 0) {
                        usbDebug("ACCESSORY_RX EOF")
                        break
                    }

                    if (count == 0) {
                        continue
                    }

                    accessoryRxBytes += count
                    accessoryRxPackets++
                    accessoryLastRxTimestamp =
                        System.currentTimeMillis()

                    val hex =
                        buffer.copyOfRange(0, count)
                            .joinToString(" ") {
                                "%02X".format(it.toInt() and 0xFF)
                            }

                    val ascii =
                        buffer.copyOfRange(0, count)
                            .map { b ->
                                val value = b.toInt() and 0xFF
                                if (value in 32..126) {
                                    value.toChar()
                                } else {
                                    '.'
                                }
                            }
                            .joinToString("")

                    accessoryLastHex =
                        if (hex.length > 1024) {
                            hex.take(1024) + " ..."
                        } else {
                            hex
                        }

                    accessoryLastAscii =
                        if (ascii.length > 512) {
                            ascii.take(512) + " ..."
                        } else {
                            ascii
                        }

                    usbDebug(
                        "ACCESSORY_RX packet=$accessoryRxPackets " +
                            "bytes=$count " +
                            "total=$accessoryRxBytes " +
                            "hex=$accessoryLastHex " +
                            "ascii=$accessoryLastAscii"
                    )
                } catch (e: Exception) {
                    if (accessoryRxRunning) {
                        usbDebug(
                            "ACCESSORY_RX read error=${e.message}"
                        )
                    }
                    break
                }
            }

            accessoryRxRunning = false

            usbDebug(
                "ACCESSORY_RX reader stopped " +
                    "packets=$accessoryRxPackets " +
                    "bytes=$accessoryRxBytes"
            )
        }.apply {
            name = "FaithControl-Accessory-RX"
            start()
        }

        return true
    } catch (e: Exception) {
        accessoryRxRunning = false

        usbDebug(
            "ACCESSORY_RX open error=${e.message}"
        )

        return false
    }
}

private fun stopAccessoryRx() {
    accessoryRxRunning = false

    try {
        accessoryReaderThread?.interrupt()
    } catch (_: Exception) {
    }

    accessoryReaderThread = null

    try {
        accessoryInputStream?.close()
    } catch (_: Exception) {
    }

    accessoryInputStream = null

    try {
        accessoryConnection?.close()
    } catch (_: Exception) {
    }

    accessoryConnection = null
}

private fun accessoryRxDetails(): Map<String, Any?> {
    val accessory =
        usbManager.accessoryList?.firstOrNull()

    return mapOf(
        "detected" to (accessory != null),
        "permission" to (
            accessory != null &&
                usbManager.hasPermission(accessory)
        ),
        "connected" to accessoryRxRunning,
        "manufacturer" to accessory?.manufacturer,
        "model" to accessory?.model,
        "version" to accessory?.version,
        "description" to accessory?.description,
        "rxBytes" to accessoryRxBytes,
        "rxPackets" to accessoryRxPackets,
        "lastRxTimestamp" to accessoryLastRxTimestamp,
        "lastHex" to accessoryLastHex,
        "lastAscii" to accessoryLastAscii
    )
}

private fun usbDebug(message: String) {
        Log.d(TAG, message)
        rawLog.add(
            "${System.currentTimeMillis()} USB_DEBUG: $message"
        )
        while (rawLog.size > 500) {
            rawLog.removeAt(0)
        }
    }

    private fun getUsbDevicesJson(): String {

        val array = JSONArray()

        for (
            (_, device)
            in usbManager.deviceList
        ) {

            val obj = JSONObject()

            obj.put(
                "deviceName",
                device.deviceName
            )

            obj.put(
                "vendorId",
                device.vendorId
            )

            obj.put(
                "productId",
                device.productId
            )

            obj.put(
                "productName",
                device.productName
                    ?: "USB Device"
            )

            obj.put(
                "manufacturerName",
                device.manufacturerName
                    ?: ""
            )

            obj.put(
                "interfaceCount",
                device.interfaceCount
            )

            obj.put(
                "permission",
                usbManager.hasPermission(
                    device
                )
            )

            array.put(obj)
        }

        if (usbManager.deviceList.isEmpty()) {
            usbDebug("NO USB DEVICES visible to UsbManager")
        }

        val accessories = usbManager.accessoryList

        if (accessories == null || accessories.isEmpty()) {
            usbDebug("NO USB ACCESSORIES visible to UsbManager")
        } else {
            usbDebug("USB ACCESSORY count=${accessories.size}")

            for (accessory in accessories) {
                usbDebug(
                    "ACCESSORY manufacturer=${accessory.manufacturer}, " +
                    "model=${accessory.model}, " +
                    "version=${accessory.version}, " +
                    "description=${accessory.description}, " +
                    "uri=${accessory.uri}, " +
                    "permission=${usbManager.hasPermission(accessory)}"
                )
            }
        }

        usbDebug("USB accessory scan finished.")

        usbDebug("USB scan finished.")

        return array.toString()
    }

    private fun requestUsbAccessoryPermission(
        result: MethodChannel.Result
    ) {
        try {
            val accessories = usbManager.accessoryList

            if (accessories == null || accessories.isEmpty()) {
                usbDebug(
                    "REQUEST_ACCESSORY_PERMISSION failed: no USB accessory"
                )
                result.error(
                    "NO_USB_ACCESSORY",
                    "No USB accessory found",
                    null
                )
                return
            }

            val accessory = accessories[0]

            usbDebug(
                "REQUEST_ACCESSORY_PERMISSION " +
                "manufacturer=${accessory.manufacturer}, " +
                "model=${accessory.model}, " +
                "version=${accessory.version}, " +
                "description=${accessory.description}, " +
                "alreadyGranted=${usbManager.hasPermission(accessory)}"
            )

            if (usbManager.hasPermission(accessory)) {
                selectedAccessory = accessory
                usbDebug(
                    "USB accessory permission already granted."
                )
                result.success(true)
                return
            }

            val intent =
                Intent(
                    this,
                    UsbPermissionReceiver::class.java
                ).apply {
                    action = USB_PERMISSION
                }

            usbDebug(
                "ACCESSORY_PERMISSION explicit receiver=" +
                    UsbPermissionReceiver::class.java.name
            )

            val pendingIntent =
                PendingIntent.getBroadcast(
                    this,
                    10001,
                    intent,
                    PendingIntent.FLAG_UPDATE_CURRENT or
                        PendingIntent.FLAG_IMMUTABLE
                )

            usbManager.requestPermission(
                accessory,
                pendingIntent
            )

            usbDebug(
                "UsbManager.requestPermission(accessory) called successfully"
            )

            result.success(true)
        } catch (e: Exception) {
            usbDebug(
                "REQUEST_ACCESSORY_PERMISSION error=${e.message}"
            )

            result.error(
                "USB_ACCESSORY_PERMISSION_ERROR",
                e.message,
                null
            )
        }
    }

    private fun requestUsbPermission(
        index: Int,
        result: MethodChannel.Result
    ) {

        try {

            val devices =
                usbManager
                    .deviceList
                    .values
                    .toList()

            if (
                index < 0 ||
                index >= devices.size
            ) {

                result.error(
                    "INVALID_DEVICE",
                    "USB device not found",
                    null
                )

                return
            }

            val device =
                devices[index]

            val intent =
                Intent(USB_PERMISSION)

            val pendingIntent =
                PendingIntent.getBroadcast(
                    this,
                    index,
                    intent,
                    PendingIntent.FLAG_UPDATE_CURRENT or
                        PendingIntent.FLAG_IMMUTABLE
                )

            usbManager.requestPermission(
                device,
                pendingIntent
            )

            usbDebug("UsbManager.requestPermission() called successfully")

            result.success(true)

        } catch (e: Exception) {

            result.error(
                "USB_PERMISSION_ERROR",
                e.message,
                null
            )
        }
    }

    private fun findPermittedDevice():
        UsbDevice? {

        if (selectedDevice != null) {
            return selectedDevice
        }

        for (
            device
            in usbManager
                .deviceList
                .values
        ) {

            if (
                usbManager.hasPermission(
                    device
                )
            ) {

                selectedDevice =
                    device

                return device
            }
        }

        return null
    }

    private fun getUsbDetailsJson():
        String {

        val device =
            findPermittedDevice()

        if (device == null) {

            return JSONObject()
                .put(
                    "error",
                    "No USB device with permission"
                )
                .toString()
        }

        val root =
            JSONObject()

        root.put(
            "deviceName",
            device.deviceName
        )

        root.put(
            "vendorId",
            device.vendorId
        )

        root.put(
            "productId",
            device.productId
        )

        root.put(
            "productName",
            device.productName
                ?: "USB Device"
        )

        root.put(
            "manufacturerName",
            device.manufacturerName
                ?: ""
        )

        root.put(
            "interfaceCount",
            device.interfaceCount
        )

        root.put(
            "hasPermission",
            usbManager.hasPermission(
                device
            )
        )

        val interfaces =
            JSONArray()

        for (
            i in 0 until device.interfaceCount
        ) {

            val usbInterface =
                device.getInterface(i)

            val interfaceObject =
                JSONObject()

            interfaceObject.put(
                "index",
                usbInterface.id
            )

            interfaceObject.put(
                "class",
                usbInterface.interfaceClass
            )

            interfaceObject.put(
                "subclass",
                usbInterface.interfaceSubclass
            )

            interfaceObject.put(
                "protocol",
                usbInterface.interfaceProtocol
            )

            interfaceObject.put(
                "endpointCount",
                usbInterface.endpointCount
            )

            val endpoints =
                JSONArray()

            for (
                e in 0 until
                    usbInterface.endpointCount
            ) {

                val endpoint =
                    usbInterface.getEndpoint(e)

                val endpointObject =
                    JSONObject()

                endpointObject.put(
                    "address",
                    endpoint.address
                )

                endpointObject.put(
                    "direction",
                    if (
                        endpoint.direction ==
                        UsbConstants.USB_DIR_IN
                    ) {
                        "IN"
                    } else {
                        "OUT"
                    }
                )

                endpointObject.put(
                    "type",
                    endpoint.type
                )

                endpointObject.put(
                    "maxPacketSize",
                    endpoint.maxPacketSize
                )

                endpoints.put(
                    endpointObject
                )
            }

            interfaceObject.put(
                "endpoints",
                endpoints
            )

            interfaces.put(
                interfaceObject
            )
        }

        root.put(
            "interfaces",
            interfaces
        )

        return root.toString()
    }

    private fun startRawLogging() {

        if (logging) {
            return
        }

        val device =
            findPermittedDevice()
                ?: return

        if (
            !usbManager.hasPermission(
                device
            )
        ) {
            return
        }

        stopRawLogging()

        connection =
            usbManager.openDevice(
                device
            )

        if (connection == null) {
            return
        }

        var targetInterface:
            UsbInterface? = null

        var targetEndpoint:
            UsbEndpoint? = null

        for (
            i in 0 until device.interfaceCount
        ) {

            val intf =
                device.getInterface(i)

            for (
                e in 0 until
                    intf.endpointCount
            ) {

                val endpoint =
                    intf.getEndpoint(e)

                if (
                    endpoint.type ==
                    UsbConstants.USB_ENDPOINT_XFER_BULK &&
                    endpoint.direction ==
                    UsbConstants.USB_DIR_IN
                ) {

                    targetInterface =
                        intf

                    targetEndpoint =
                        endpoint

                    break
                }
            }

            if (
                targetEndpoint != null
            ) {
                break
            }
        }

        if (
            targetInterface == null ||
            targetEndpoint == null
        ) {

            connection?.close()
            connection = null

            return
        }

        claimedInterface =
            targetInterface

        readEndpoint =
            targetEndpoint

        if (
            connection?.claimInterface(
                targetInterface,
                true
            ) != true
        ) {

            connection?.close()
            connection = null

            return
        }

        logging = true

        readerThread =
            thread(
                start = true,
                name =
                    "FaithControl-USB-RX"
            ) {

                val buffer =
                    ByteArray(16384)

                while (logging) {

                    try {

                        val count =
                            connection?.bulkTransfer(
                                targetEndpoint,
                                buffer,
                                buffer.size,
                                250
                            ) ?: -1

                        if (count > 0) {

                            val bytes =
                                buffer
                                    .copyOf(
                                        count
                                    )

                            val hex =
                                bytes.joinToString(
                                    " "
                                ) {
                                    "%02X".format(
                                        it.toInt()
                                            and 0xFF
                                    )
                                }

                            rawLog.add(
                                "${System.currentTimeMillis()}  RX  $hex"
                            )

                            while (
                                rawLog.size > 500
                            ) {
                                rawLog.removeAt(
                                    0
                                )
                            }
                        }

                    } catch (_: Exception) {

                        break
                    }
                }
            }
    }

    private fun stopRawLogging() {

        logging = false

        try {
            readerThread?.join(300)
        } catch (_: Exception) {
        }

        readerThread = null

        try {

            if (
                connection != null &&
                claimedInterface != null
            ) {

                connection?.releaseInterface(
                    claimedInterface
                )
            }

        } catch (_: Exception) {
        }

        try {
            connection?.close()
        } catch (_: Exception) {
        }

        connection = null
        claimedInterface = null
        readEndpoint = null
    }
}
