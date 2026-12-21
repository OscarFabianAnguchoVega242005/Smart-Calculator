package com.devpro.smartcalculator

import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.security.MessageDigest

/**
 * Instalador de actualizaciones dentro de la app: Flutter descarga el APK en
 * cache/actualizaciones y este canal lo verifica y abre el instalador de
 * Android (el usuario solo confirma "Instalar"). Misma mecánica que SmartTank.
 */
class MainActivity : FlutterActivity() {
    private val canal = "smartcalculator/instalador"
    private val pedirPermiso = 4721
    private var resultadoPermiso: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, canal)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "carpeta" -> {
                        val dir = File(cacheDir, "actualizaciones")
                        dir.mkdirs()
                        result.success(dir.absolutePath)
                    }
                    "puedeInstalar" -> result.success(puedeInstalar())
                    "pedirPermiso" -> abrirPermiso(result)
                    "verificar" -> result.success(
                        verificar(
                            call.argument<String>("ruta")!!,
                            call.argument<String>("sha256"),
                        )
                    )
                    "instalar" -> {
                        try {
                            instalar(File(call.argument<String>("ruta")!!))
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("instalar", e.message, null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun puedeInstalar(): Boolean =
        Build.VERSION.SDK_INT < Build.VERSION_CODES.O ||
            packageManager.canRequestPackageInstalls()

    /** Abre el ajuste "Instalar apps desconocidas" de la app (solo 1 vez). */
    private fun abrirPermiso(result: MethodChannel.Result) {
        if (puedeInstalar()) {
            result.success(true)
            return
        }
        resultadoPermiso?.success(false)
        resultadoPermiso = result
        @Suppress("DEPRECATION")
        startActivityForResult(
            Intent(
                Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                Uri.parse("package:$packageName"),
            ),
            pedirPermiso,
        )
    }

    @Deprecated("API de actividad clásica; suficiente para este ajuste")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        @Suppress("DEPRECATION")
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == pedirPermiso) {
            resultadoPermiso?.success(puedeInstalar())
            resultadoPermiso = null
        }
    }

    /**
     * "ok" si el archivo es un APK de esta misma app y coincide con el
     * SHA-256 publicado; si no, el motivo ("hash", "paquete" o "firma").
     */
    private fun verificar(ruta: String, sha256: String?): String {
        val archivo = File(ruta)
        if (!sha256.isNullOrBlank()) {
            val md = MessageDigest.getInstance("SHA-256")
            archivo.inputStream().use { entrada ->
                val buf = ByteArray(64 * 1024)
                while (true) {
                    val n = entrada.read(buf)
                    if (n < 0) break
                    md.update(buf, 0, n)
                }
            }
            val hex = md.digest().joinToString("") { "%02x".format(it) }
            if (!hex.equals(sha256.trim(), ignoreCase = true)) return "hash"
        }
        @Suppress("DEPRECATION")
        val info = packageManager.getPackageArchiveInfo(ruta, 0)
        if (info?.packageName != packageName) return "paquete"
        if (!mismaFirma(ruta)) return "firma"
        return "ok"
    }

    /** Android rechaza una actualización firmada con otra clave. */
    private fun mismaFirma(ruta: String): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.P) return true
        val flag = PackageManager.GET_SIGNING_CERTIFICATES
        val nueva = packageManager.getPackageArchiveInfo(ruta, flag)
            ?.signingInfo?.apkContentsSigners ?: return true
        val actual = packageManager.getPackageInfo(packageName, flag)
            .signingInfo?.apkContentsSigners ?: return true
        return nueva.toSet() == actual.toSet()
    }

    private fun instalar(apk: File) {
        val intent = Intent(Intent.ACTION_VIEW)
        val uri = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            intent.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            FileProvider.getUriForFile(this, "$packageName.actualizaciones", apk)
        } else {
            Uri.fromFile(apk)
        }
        intent.setDataAndType(uri, "application/vnd.android.package-archive")
        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        startActivity(intent)
    }
}
