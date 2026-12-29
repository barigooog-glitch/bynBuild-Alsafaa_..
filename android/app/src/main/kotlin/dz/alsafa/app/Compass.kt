package dz.alsafa.app

import android.app.Activity
import android.hardware.GeomagneticField
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.view.Surface
import io.flutter.plugin.common.EventChannel
import kotlin.math.abs

/** يبث اتجاه أعلى الشاشة بالنسبة للشمال الحقيقي. */
class Compass(private val activity: Activity) : EventChannel.StreamHandler, SensorEventListener {
    private var manager: SensorManager? = null
    private var sink: EventChannel.EventSink? = null
    private var declination = 0f
    private var accuracy = SensorManager.SENSOR_STATUS_ACCURACY_HIGH

    override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
        val args = arguments as? Map<*, *>
        val lat = (args?.get("lat") as? Double ?: 0.0).toFloat()
        val lon = (args?.get("lon") as? Double ?: 0.0).toFloat()
        declination = GeomagneticField(lat, lon, 0f, System.currentTimeMillis()).declination
        val sensors = activity.getSystemService(Activity.SENSOR_SERVICE) as SensorManager
        val rotation = sensors.getDefaultSensor(Sensor.TYPE_ROTATION_VECTOR)
            ?: sensors.getDefaultSensor(Sensor.TYPE_GEOMAGNETIC_ROTATION_VECTOR)
        val magnetic = sensors.getDefaultSensor(Sensor.TYPE_MAGNETIC_FIELD)
        if (rotation == null || magnetic == null) {
            events.error("NO_SENSOR", "No compass sensor", null)
            return
        }
        sink = events
        manager = sensors
        sensors.registerListener(this, rotation, SensorManager.SENSOR_DELAY_UI)
        // يُسجَّل لمعرفة دقة المعايرة المغناطيسية.
        sensors.registerListener(this, magnetic, SensorManager.SENSOR_DELAY_NORMAL)
    }

    override fun onCancel(arguments: Any?) {
        manager?.unregisterListener(this)
        manager = null
        sink = null
    }

    @Suppress("DEPRECATION")
    override fun onSensorChanged(event: SensorEvent) {
        if (event.sensor.type == Sensor.TYPE_MAGNETIC_FIELD) {
            accuracy = event.accuracy
            return
        }
        val matrix = FloatArray(9)
        SensorManager.getRotationMatrixFromVector(matrix, event.values)
        val (x, y) = when (activity.windowManager.defaultDisplay.rotation) {
            Surface.ROTATION_90 -> SensorManager.AXIS_Y to SensorManager.AXIS_MINUS_X
            Surface.ROTATION_180 -> SensorManager.AXIS_MINUS_X to SensorManager.AXIS_MINUS_Y
            Surface.ROTATION_270 -> SensorManager.AXIS_MINUS_Y to SensorManager.AXIS_X
            else -> SensorManager.AXIS_X to SensorManager.AXIS_Y
        }
        val remapped = FloatArray(9)
        SensorManager.remapCoordinateSystem(matrix, x, y, remapped)
        val angles = SensorManager.getOrientation(remapped, FloatArray(3))
        val heading = (Math.toDegrees(angles[0].toDouble()) + declination + 360) % 360
        val tilted = abs(Math.toDegrees(angles[1].toDouble())) > 35 || abs(Math.toDegrees(angles[2].toDouble())) > 35
        sink?.success(mapOf("heading" to heading, "accuracy" to accuracy, "tilted" to tilted))
    }

    override fun onAccuracyChanged(sensor: Sensor, value: Int) {
        if (sensor.type == Sensor.TYPE_MAGNETIC_FIELD) accuracy = value
    }
}
