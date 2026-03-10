//
//  AnalyticsEvents.swift
//  EyezonBusiness
//
//  Created by Danik Lubohinec on 18.11.2020.
//  Copyright © 2020 Eyezon. All rights reserved.
//

import FirebaseAnalytics

func logEvents(_ event: String) {
    Analytics.logEvent(event, parameters: nil)
}

let ScreenDialogsActive = "screen_dialogs_active"
let ScreenDialogsAccepted = "screen_dialogs_accepted"
let ScreenDialogsHistory = "screen_dialogs_history"
let ScreenTransactionsHistory = "screen_transactions_history"
let ScreenWallet = "screen_wallet"
let ScreenMarket = "screen_market"
let ScreenSettings = "screen_settings"
let ScreenProductPage = "screen_product_page"
let ScreenAnswerTemplates = "screen_answer_templates"
let ScreenWorkingHours = "screen_working_hours"
let ScreenUseAnswerTemplates = "screen_use_answer_templates"
let ScreenReturnDialog = "screen_return_dialog"
let ScreenAppointment = "screen_appointment"
let ScreenDialogMenu = "screen_dialog_menu"

let ActionSendText = "action_send_text"
let ActionSendStream = "action_send_stream"
let ActionSendPhoto = "action_send_photo"
let ActionSendVoice = "action_send_voice"
let ActionSendVideo = "action_send_video"

let ActionOpenImageAccepted = "action_open_image_accepted"
let ActionOpenImageHistory = "action_open_image_history"
let ActionOpenVideoAccepted = "action_open_video_accepted"
let ActionOpenVideoHistory = "action_open_video_history"
let ActionOpenVoiceAccepted = "action_open_voice_accepted"
let ActionOpenVoiceHistory = "action_open_voice_history"

let ActionSelectContentAccepted = "action_select_content_accepted"
let ActionSelectContentHistory = "action_select_content_history"

let ActionLogOut = "action_log_out"
let ActionSwitchMainWindow = "action_switch_main_window"
let ActionShowDrawing = "action_show_drawing"
let ActionScreenSharing = "action_screen_sharing"
let ActionScreenSharingClick = "action_screen_sharing_click"

let ActionDialogAccept = "action_dialog_accept"
let ActionDialogMarkAsSpam = "action_dialog_mark_as_spam"
let ActionDialogDelete = "action_dialog_delete"
let ActionDialogsDelete = "action_dialogs_delete"

let ActionMessageDelete = "action_message_delete"

let ActionPendingCouponWalletClick = "action_pending_coupon_wallet_click"
let ActionCouponWalletClick = "action_coupon_wallet_click"
let ActionCouponWalletUse = "action_coupon_wallet_use"
let ActionCouponMarketClick = "action_coupon_market_click"
let ActionCouponMarketBuy = "action_coupon_market_buy"

let ActionDateChipsClick = "action_date_chips_click"
let ActionDateCalendarClick = "action_date_calendar_click"

let ActionAppointment = "action_appointment"
let ActionReturnDialog = "action_return_dialog"
let ActionUseAnswerTemplate = "action_use_answer_template"

let ActionDialogClickActive = "action_dialog_click_active"
let ActionDialogClickAccepted = "action_dialog_click_accepted"
let ActionDialogClickHistory = "action_dialog_click_history"

let Action2WayVideo = "action_2_way_video"
let ActionStartBarcodeScanner = "action_start_barcode_scanner"
let ActionScanBarcodeSuccess = "action_scan_barcode_success"
let ActionScanBarcodeError = "action_scan_barcode_error"

let ActionSubtitlesRequested = "action_subtitles_requested"
let ActionSubtitlesAccepted = "action_subtitles_accepted"
let ActionSubtitlesDeclined = "action_subtitles_declined"
