package com.yarkintas.harcama_takibi

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Bundle
import android.provider.DocumentsContract
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.OutputStreamWriter
import java.nio.charset.StandardCharsets

class MainActivity : FlutterFragmentActivity() {
    companion object {
        const val CHANNEL_NAME = "com.yarkintas.harcama_takibi/android_platform"
        const val WIDGET_PREFS_NAME = "expense_tracker_widget_prefs"
        const val EXTRA_QUICK_ACTION = "quick_action"
        const val KEY_PERIOD_LABEL = "periodLabel"
        const val KEY_BALANCE_TEXT = "balanceText"
        const val KEY_INCOME_TEXT = "incomeText"
        const val KEY_EXPENSE_TEXT = "expenseText"
        const val KEY_IS_PRIVACY_MODE = "isPrivacyMode"
        const val KEY_UPDATED_AT = "updatedAt"
        private const val REQUEST_CODE_PICK_BACKUP_FOLDER = 9104
    }

    private var methodChannel: MethodChannel? = null
    private var pendingQuickAction: String? = null
    private var pendingFolderResult: MethodChannel.Result? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        captureQuickAction(intent, notifyIfAttached = false)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        captureQuickAction(intent, notifyIfAttached = true)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL_NAME)
        methodChannel = channel
        channel.setMethodCallHandler { call, result ->
            handleMethodCall(call, result)
        }
    }

    private fun captureQuickAction(intent: Intent?, notifyIfAttached: Boolean) {
        val action = intent?.getStringExtra(EXTRA_QUICK_ACTION) ?: return
        if (action.isBlank()) return
        intent.removeExtra(EXTRA_QUICK_ACTION)
        val channel = methodChannel
        if (notifyIfAttached && channel != null) {
            channel.invokeMethod("onQuickAction", action)
        } else {
            pendingQuickAction = action
        }
    }

    private fun handleMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "updateHomeWidget" -> {
                val periodLabel = call.argument<String>("periodLabel") ?: "Bu Ay"
                val balanceText = call.argument<String>("balanceText") ?: "₺0,00"
                val incomeText = call.argument<String>("incomeText") ?: "₺0,00"
                val expenseText = call.argument<String>("expenseText") ?: "₺0,00"
                val isPrivacyMode = call.argument<Boolean>("isPrivacyMode") ?: false
                val updatedAt = call.argument<String>("updatedAt") ?: ""

                val prefs = applicationContext.getSharedPreferences(
                    WIDGET_PREFS_NAME,
                    Context.MODE_PRIVATE,
                )
                prefs.edit()
                    .putString(KEY_PERIOD_LABEL, periodLabel)
                    .putString(KEY_BALANCE_TEXT, balanceText)
                    .putString(KEY_INCOME_TEXT, incomeText)
                    .putString(KEY_EXPENSE_TEXT, expenseText)
                    .putBoolean(KEY_IS_PRIVACY_MODE, isPrivacyMode)
                    .putString(KEY_UPDATED_AT, updatedAt)
                    .apply()

                ExpenseWidgetProvider.updateAllWidgets(applicationContext)
                result.success(null)
            }

            "consumeLaunchAction" -> {
                val action = pendingQuickAction
                pendingQuickAction = null
                result.success(action)
            }

            "pickAutoBackupFolder" -> {
                pendingFolderResult?.success(null)
                pendingFolderResult = result
                try {
                    val intent = Intent(Intent.ACTION_OPEN_DOCUMENT_TREE).apply {
                        addFlags(
                            Intent.FLAG_GRANT_READ_URI_PERMISSION or
                                Intent.FLAG_GRANT_WRITE_URI_PERMISSION or
                                Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION,
                        )
                    }
                    @Suppress("DEPRECATION")
                    startActivityForResult(intent, REQUEST_CODE_PICK_BACKUP_FOLDER)
                } catch (_: Exception) {
                    pendingFolderResult = null
                    result.success(null)
                }
            }

            "writeFileToBackupFolder" -> {
                val treeUriStr = call.argument<String>("treeUri")
                val fileName = call.argument<String>("fileName")
                val content = call.argument<String>("content")
                if (treeUriStr.isNullOrBlank() || fileName.isNullOrBlank() || content == null) {
                    result.success(false)
                    return
                }
                val ok = writeFileToTreeUri(treeUriStr, fileName, content)
                result.success(ok)
            }

            else -> result.notImplemented()
        }
    }

    @Suppress("DEPRECATION")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode == REQUEST_CODE_PICK_BACKUP_FOLDER) {
            val callback = pendingFolderResult
            pendingFolderResult = null
            if (resultCode == Activity.RESULT_OK && data?.data != null) {
                val treeUri = data.data!!
                try {
                    val takeFlags = (data.flags and
                        (Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION))
                    val effectiveFlags = if (takeFlags != 0) {
                        takeFlags
                    } else {
                        Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION
                    }
                    contentResolver.takePersistableUriPermission(treeUri, effectiveFlags)
                } catch (_: SecurityException) {
                    // Proceed returning URI even if device restricts persisting flags.
                }
                callback?.success(treeUri.toString())
            } else {
                callback?.success(null)
            }
            return
        }
        super.onActivityResult(requestCode, resultCode, data)
    }

    private fun writeFileToTreeUri(
        treeUriStr: String,
        fileName: String,
        content: String,
    ): Boolean {
        return try {
            val treeUri = Uri.parse(treeUriStr)
            val docId = DocumentsContract.getTreeDocumentId(treeUri)
            val parentDocUri = DocumentsContract.buildDocumentUriUsingTree(treeUri, docId)
            val childrenUri = DocumentsContract.buildChildDocumentsUriUsingTree(treeUri, docId)

            var targetUri: Uri? = null
            contentResolver.query(
                childrenUri,
                arrayOf(
                    DocumentsContract.Document.COLUMN_DOCUMENT_ID,
                    DocumentsContract.Document.COLUMN_DISPLAY_NAME,
                ),
                null,
                null,
                null,
            )?.use { cursor ->
                val idIdx = cursor.getColumnIndexOrThrow(DocumentsContract.Document.COLUMN_DOCUMENT_ID)
                val nameIdx = cursor.getColumnIndexOrThrow(DocumentsContract.Document.COLUMN_DISPLAY_NAME)
                while (cursor.moveToNext()) {
                    if (cursor.getString(nameIdx) == fileName) {
                        val existingId = cursor.getString(idIdx)
                        targetUri = DocumentsContract.buildDocumentUriUsingTree(treeUri, existingId)
                        break
                    }
                }
            }

            if (targetUri == null) {
                targetUri = DocumentsContract.createDocument(
                    contentResolver,
                    parentDocUri,
                    "application/json",
                    fileName,
                )
            }

            val finalUri = targetUri ?: return false
            val stream = contentResolver.openOutputStream(finalUri, "wt")
                ?: contentResolver.openOutputStream(finalUri, "w")
                ?: return false
            stream.use { os ->
                OutputStreamWriter(os, StandardCharsets.UTF_8).use { writer ->
                    writer.write(content)
                    writer.flush()
                }
            }
            true
        } catch (_: Exception) {
            false
        }
    }
}
