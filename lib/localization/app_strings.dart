import 'package:flutter/material.dart';

class AppStrings {
  AppStrings(this.locale);

  final Locale locale;

  static AppStrings of(BuildContext context) {
    return AppStrings(Localizations.localeOf(context));
  }

  String get _code => locale.languageCode;

  static const _values = <String, Map<String, String>>{
    'en': {
      'appTitle': 'AI Assistant',
      'dashboard': 'Dashboard',
      'language': 'Language',
      'theme': 'Theme',
      'systemDefault': 'System default',
      'english': 'English',
      'hindi': 'Hindi',
      'spanish': 'Spanish',
      'tamil': 'Tamil',
      'light': 'Light',
      'dark': 'Dark',
      'refresh': 'Refresh',
      'logout': 'Logout',
      'newChat': 'New chat',
      'recentConversations': 'Recent conversations',
      'searchConversations': 'Search conversations and messages',
      'search': 'Search',
      'clear': 'Clear',
      'smartReminders': 'Smart reminders',
      'voiceAssistant': 'Voice assistant',
      'translation': 'Translation',
      'manageModules': 'Manage modules',
      'startConversation': 'Start a conversation',
      'conversationalOnboarding': 'Conversational onboarding',
      'onboardingTitle': 'Set up your workspace with AI',
      'onboardingSubtitle': 'Answer a few short questions and get a personalized starting plan.',
      'skipForNow': 'Skip for now',
      'onboardingWelcome': 'Welcome. I will help tailor your workspace before you begin.',
      'onboardingRoleQuestion': 'What best describes your role?',
      'onboardingRoleHint': 'Examples: Founder, student, sales manager',
      'onboardingGoalQuestion': 'What do you want the assistant to help with first?',
      'onboardingGoalHint': 'Examples: manage support email, plan my tasks, learn faster',
      'onboardingExperienceQuestion': 'How comfortable are you with AI tools today?',
      'onboardingPrioritiesQuestion': 'Which areas matter most right now? Pick at least one.',
      'onboardingContinue': 'Continue',
      'onboardingGeneratePlan': 'Generate my plan',
      'onboardingPreparingPlan': 'Preparing your onboarding plan...',
      'onboardingPlanReady': 'Your onboarding plan is ready.',
      'onboardingProfileSummary': 'Saved workspace profile',
      'roleLabel': 'Role',
      'goalLabel': 'Goal',
      'prioritiesLabel': 'Priority setup',
      'finishSetup': 'Finish setup',
      'onboardingError': 'Failed to generate onboarding plan',
      'experienceBeginner': 'Beginner',
      'experienceIntermediate': 'Intermediate',
      'experienceAdvanced': 'Advanced',
      'welcomeBack': 'Welcome back',
      'signInSubtitle': 'Sign in to continue to your account.',
      'signIn': 'Sign in',
      'enterDetails': 'Enter your details below.',
      'email': 'Email',
      'password': 'Password',
      'login': 'Login',
      'createAccount': 'Create account',
      'createYourAccount': 'Create your account',
      'registerSubtitle': 'Start with a simple account. You can add more features later.',
      'register': 'Register',
      'organization': 'Organization',
      'fullName': 'Full name',
      'backToLogin': 'Back to login',
      'chat': 'Chat',
      'renameConversation': 'Rename conversation',
      'deleteConversation': 'Delete conversation',
      'regenerateLastResponse': 'Regenerate last response',
      'contextMemoryOn': 'Context memory is on: replies use recent conversation history.',
      'thinking': 'Thinking...',
      'regeneratingResponse': 'Regenerating response...',
      'updatingEditedMessage': 'Updating edited message...',
      'editResend': 'Edit & resend',
      'regenerate': 'Regenerate',
      'typeMessage': 'Type a message...',
      'openIntegrations': 'Open integrations',
      'controlCenter': 'Control center',
      'dashboardSubtitle': 'A focused dashboard for conversations, activity, and the modules you add next.',
      'conversationsCount': 'Conversations',
      'latestUpdate': 'Latest update',
      'status': 'Status',
      'ready': 'Ready',
      'latestEmpty': 'No activity yet',
      'conversationActionSubtitle': 'Open a clean workspace for your next request.',
      'modulesSubtitle': 'Connect and organize product capabilities.',
      'remindersSubtitle': 'Create manual or AI reminders with recurrence.',
      'voiceAssistantSubtitle': 'Speak, read the text, and hear it back.',
      'favoritesDashboard': 'Favorites dashboard',
      'favoritesSubtitle': 'Pin and organize your most-used prompts and AI responses.',
      'noFavoritesYet': 'No favorites yet. Pin a prompt or reply from chat to keep it here.',
      'savedPrompt': 'Saved prompt',
      'savedResponse': 'Saved response',
      'pinToFavorites': 'Pin to favorites',
      'unpinFromFavorites': 'Unpin from favorites',
      'removeFavorite': 'Remove favorite',
      'favoriteRemoved': 'Favorite removed',
      'failedRemoveFavorite': 'Failed to remove favorite',
      'failedUpdateFavorite': 'Failed to update favorite',
      'openConversationSemantic': 'Open',
      'updatedPrefix': 'Updated',
      'untitledConversation': 'Untitled conversation',
      'deleteConversationQuestion': 'Delete conversation?',
      'deleteConversationBody': 'This will permanently delete',
      'cancel': 'Cancel',
      'delete': 'Delete',
      'conversationDeleted': 'Conversation deleted',
      'failedLoadConversations': 'Failed to load conversations',
      'failedDeleteConversation': 'Failed to delete conversation',
      'noConversationsYet': 'No conversations yet',
      'emptyConversationSubtitle': 'Create your first conversation and it will appear here.',
      'tryAgain': 'Try again',
      'loginFailed': 'Login failed',
      'registrationFailed': 'Registration failed',
      'emailRequired': 'Email is required',
      'enterValidEmail': 'Enter a valid email',
      'passwordRequired': 'Password is required',
      'passwordMinLength': 'Password must be at least 6 characters',
      'requiredSuffix': 'is required',
      'organizationName': 'Organization name',
      'fullNameOptional': 'Full name (optional)',
      'passwordMin6Label': 'Password (min 6 chars)',
      'secureAccess': 'Secure access',
      'fastSignIn': 'Fast sign in',
      'crossDeviceReady': 'Cross-device ready',
      'accountSetup': 'Account setup',
      'protectedLogin': 'Protected login',
      'readyToExpand': 'Ready to expand',
      'showPassword': 'Show password',
      'hidePassword': 'Hide password',
      'workspaceAccess': 'WORKSPACE ACCESS',
      'secureWorkspaceAccess': 'Secure workspace access',
      'authFooter': '© 2024 Equinox Corporate. Architectural Clarity.',
      'mail': 'Mail',
      'compose': 'Compose',
      'connectGmail': 'Connect Gmail',
      'disconnect': 'Disconnect',
      'gmailConnected': 'Gmail connected',
      'connectGmailToLoadMail': 'Connect Gmail to load mail',
      'searchMailbox': 'Search',
      'connectGmailToOpenMailbox': 'Connect Gmail to open your mailbox',
      'mailboxConnectionSubtitle': 'Inbox, Sent, Drafts, Starred, Spam, and Trash will appear here after connection.',
      'noDraftsFound': 'No drafts found',
      'savedDraftsAppearHere': 'Saved draft emails will show here and in Gmail Drafts.',
      'noDraftMatchesSearch': 'No draft matched your search.',
      'noMailFound': 'No mail found',
      'mailFolderEmpty': 'This Gmail folder is empty or has no recent threads.',
      'noThreadMatchesSearch': 'No thread matched your search in this mailbox.',
      'loadMore': 'Load more',
      'loadingText': 'Loading...',
      'draft': 'Draft',
      'noRecipientYet': 'No recipient yet',
      'toLabel': 'To',
      'noParticipants': 'No participants',
      'messagesShort': 'msgs',
      'close': 'Close',
      'send': 'Send',
      'saveDraft': 'Save draft',
      'saving': 'Saving...',
      'sending': 'Sending...',
      'generate': 'Generate',
      'generating': 'Generating...',
      'composeEmail': 'Compose email',
      'composeEmailSubtitle': 'Write a polished email, then save it to Gmail or send it right away.',
      'brief': 'Brief',
      'draftBody': 'Draft body',
      'describeEmailPrompt': 'Please describe the email you want to write',
      'generateOrTypeEmailFirst': 'Generate or type an email body first',
      'draftSavedToGmail': 'Draft saved to Gmail',
      'emailSent': 'Email sent',
      'failedLoadEmailAssistant': 'Failed to load email assistant',
      'failedCreateGmailLink': 'Failed to create Gmail connect link',
      'failedDisconnectGmail': 'Failed to disconnect Gmail',
      'failedGenerateDraft': 'Failed to generate draft',
      'failedSaveDraft': 'Failed to save draft',
      'failedSendEmail': 'Failed to send email',
      'openUrlCompleteConsent': 'Open this URL in a browser, complete Gmail consent, then come back and tap Refresh.',
      'voiceLanguage': 'Voice language',
      'autoDetect': 'Auto detect',
      'tapMicToSpeak': 'Tap the mic and start speaking.',
      'listening': 'Listening...',
      'speechRecognized': 'Speech recognized.',
      'readyToListenAgain': 'Ready to listen again.',
      'speechRecognitionUnavailable': 'Speech recognition is not available on this device.',
      'listeningStopped': 'Listening stopped.',
      'speakingBack': 'Speaking back...',
      'clearText': 'Clear',
      'simpleVoiceAssistant': 'Simple Voice Assistant',
      'startListening': 'Start listening',
      'stopListening': 'Stop listening',
      'recognizedText': 'Recognized text',
      'speechAppearsHere': 'Your speech will appear here.',
      'speakAgain': 'Speak again',
      'rememberAnythingNaturally': 'Remember anything, naturally',
      'reminderHeroSubtitle': 'Create manual reminders or let AI understand natural language like "remind me every Friday at 6pm to send the report".',
      'aiReminder': 'AI reminder',
      'aiReminderExample': 'Example: remind me tomorrow at 9am to call Priya',
      'createWithAi': 'Create with AI',
      'creating': 'Creating...',
      'searchReminders': 'Search reminders',
      'active': 'Active',
      'completed': 'Completed',
      'all': 'All',
      'reminder': 'Reminder',
      'noRemindersYet': 'No reminders here yet',
      'createReminderSubtitle': 'Create one manually or describe it with AI.',
      'testNotification': 'Test notification',
      'testNotificationSent': 'Test notification sent',
      'testNotificationFailed': 'Test notification failed. Check notification and alarm permissions.',
      'smartNotifications': 'Smart notifications',
      'smartNotificationsSubtitle': 'Context-aware alerts based on overdue reminders and what is coming up next.',
      'dailySummaryAutomation': 'Daily summary automation',
      'dailySummaryAt': 'Daily summary time',
      'overdueNudgeAutomation': 'Overdue re-alerts',
      'smartNotificationSettingsSaved': 'Smart notification settings saved',
      'smartNotificationAutoSummarySent': 'Daily smart summary sent automatically',
      'smartNotificationAutoNudgeSent': 'Overdue reminder nudge sent automatically',
      'smartSummary': 'Smart summary',
      'sendSmartSummary': 'Send smart summary',
      'smartSummarySent': 'Smart summary notification sent',
      'missedReminderNudge': 'Missed reminder nudge',
      'sendMissedReminderNudge': 'Nudge missed reminder',
      'missedReminderNudgeSent': 'Missed reminder nudge sent',
      'noMissedReminders': 'No missed reminders right now',
      'noUpcomingReminders': 'No upcoming reminders right now',
      'failedSendSmartNotification': 'Failed to send smart notification',
      'dueToday': 'Due today',
      'overdue': 'Overdue',
      'upNext': 'Up next',
      'failedLoadReminders': 'Failed to load reminders',
      'failedCreateReminderWithAi': 'Failed to create reminder with AI',
      'failedSaveReminder': 'Failed to save reminder',
      'failedCompleteReminder': 'Failed to complete reminder',
      'failedDeleteReminder': 'Failed to delete reminder',
      'createReminder': 'Create reminder',
      'editReminder': 'Edit reminder',
      'title': 'Title',
      'notes': 'Notes',
      'dueDateAndTime': 'Due date and time',
      'repeat': 'Repeat',
      'doesNotRepeat': 'Does not repeat',
      'daily': 'Daily',
      'weekly': 'Weekly',
      'monthly': 'Monthly',
      'yearly': 'Yearly',
      'save': 'Save',
      'titleRequired': 'Title is required',
      'chooseFutureDateTime': 'Choose a future date and time',
      'aiReminderCreatedScheduled': 'AI reminder created and notification scheduled',
      'aiReminderCreatedNotScheduled': 'AI reminder created, but notification was not scheduled',
      'reminderSavedScheduled': 'Reminder saved and notification scheduled',
      'reminderSavedNotScheduled': 'Reminder saved, but notification was not scheduled',
      'reminderCreatedNotificationFailed': 'Reminder saved, but local notification could not be scheduled',
      'deleteReminderQuestion': 'Delete reminder?',
      'deleteReminderBody': 'This will permanently delete',
      'due': 'Due',
      'oneTime': 'One-time',
      'localAlert': 'Local alert',
      'complete': 'Complete',
      'edit': 'Edit',
    },
    'hi': {
      'appTitle': 'एआई असिस्टेंट',
      'dashboard': 'डैशबोर्ड',
      'language': 'भाषा',
      'theme': 'थीम',
      'systemDefault': 'सिस्टम डिफॉल्ट',
      'english': 'अंग्रेज़ी',
      'hindi': 'हिंदी',
      'spanish': 'स्पेनिश',
      'tamil': 'तमिल',
      'light': 'लाइट',
      'dark': 'डार्क',
      'refresh': 'रिफ्रेश',
      'logout': 'लॉग आउट',
      'newChat': 'नई चैट',
      'recentConversations': 'हाल की बातचीत',
      'searchConversations': 'बातचीत और संदेश खोजें',
      'search': 'खोजें',
      'clear': 'साफ करें',
      'smartReminders': 'स्मार्ट रिमाइंडर',
      'voiceAssistant': 'वॉइस असिस्टेंट',
      'manageModules': 'मॉड्यूल प्रबंधित करें',
      'startConversation': 'नई बातचीत शुरू करें',
      'welcomeBack': 'वापसी पर स्वागत है',
      'signInSubtitle': 'अपने खाते में जारी रखने के लिए साइन इन करें।',
      'signIn': 'साइन इन',
      'enterDetails': 'नीचे अपनी जानकारी दर्ज करें।',
      'email': 'ईमेल',
      'password': 'पासवर्ड',
      'login': 'लॉगिन',
      'createAccount': 'खाता बनाएं',
      'createYourAccount': 'अपना खाता बनाएं',
      'registerSubtitle': 'सरल खाते से शुरुआत करें। बाद में और सुविधाएँ जोड़ सकते हैं।',
      'register': 'रजिस्टर',
      'organization': 'संगठन',
      'fullName': 'पूरा नाम',
      'backToLogin': 'लॉगिन पर वापस जाएँ',
      'chat': 'चैट',
      'renameConversation': 'बातचीत का नाम बदलें',
      'deleteConversation': 'बातचीत हटाएँ',
      'regenerateLastResponse': 'अंतिम उत्तर फिर से बनाएं',
      'contextMemoryOn': 'कॉन्टेक्स्ट मेमोरी चालू है: उत्तर हाल की बातचीत का उपयोग करते हैं।',
      'thinking': 'सोच रहा है...',
      'regeneratingResponse': 'उत्तर फिर से बनाया जा रहा है...',
      'updatingEditedMessage': 'संपादित संदेश अपडेट किया जा रहा है...',
      'editResend': 'संपादित करें और फिर भेजें',
      'regenerate': 'फिर से बनाएं',
      'typeMessage': 'संदेश लिखें...',
      'openIntegrations': 'इंटीग्रेशन खोलें',
      'controlCenter': 'कंट्रोल सेंटर',
      'dashboardSubtitle': 'बातचीत, गतिविधि और आपके अगले मॉड्यूल के लिए एक केंद्रित डैशबोर्ड।',
      'conversationsCount': 'बातचीत',
      'latestUpdate': 'नवीनतम अपडेट',
      'status': 'स्थिति',
      'ready': 'तैयार',
      'latestEmpty': 'अभी कोई गतिविधि नहीं',
      'conversationActionSubtitle': 'अपने अगले अनुरोध के लिए एक साफ कार्यक्षेत्र खोलें।',
      'modulesSubtitle': 'उत्पाद क्षमताओं को जोड़ें और व्यवस्थित करें।',
      'remindersSubtitle': 'मैन्युअल या AI रिमाइंडर दोहराव के साथ बनाएं।',
      'voiceAssistantSubtitle': 'बोलें, पाठ पढ़ें, और उसे सुनें।',
      'openConversationSemantic': 'खोलें',
      'updatedPrefix': 'अपडेट',
      'untitledConversation': 'बिना शीर्षक की बातचीत',
      'deleteConversationQuestion': 'बातचीत हटाएँ?',
      'deleteConversationBody': 'यह स्थायी रूप से हटा देगा',
      'cancel': 'रद्द करें',
      'delete': 'हटाएँ',
      'conversationDeleted': 'बातचीत हटा दी गई',
      'failedLoadConversations': 'बातचीत लोड नहीं हो सकी',
      'failedDeleteConversation': 'बातचीत हटाई नहीं जा सकी',
      'noConversationsYet': 'अभी कोई बातचीत नहीं',
      'emptyConversationSubtitle': 'अपनी पहली बातचीत बनाएं और वह यहाँ दिखाई देगी।',
      'tryAgain': 'फिर कोशिश करें',
      'loginFailed': 'लॉगिन असफल रहा',
      'registrationFailed': 'रजिस्ट्रेशन असफल रहा',
      'emailRequired': 'ईमेल आवश्यक है',
      'enterValidEmail': 'मान्य ईमेल दर्ज करें',
      'passwordRequired': 'पासवर्ड आवश्यक है',
      'passwordMinLength': 'पासवर्ड कम से कम 6 अक्षरों का होना चाहिए',
      'requiredSuffix': 'आवश्यक है',
      'organizationName': 'संगठन का नाम',
      'fullNameOptional': 'पूरा नाम (वैकल्पिक)',
      'passwordMin6Label': 'पासवर्ड (कम से कम 6 अक्षर)',
      'secureAccess': 'सुरक्षित एक्सेस',
      'fastSignIn': 'तेज़ साइन इन',
      'crossDeviceReady': 'क्रॉस-डिवाइस तैयार',
      'accountSetup': 'अकाउंट सेटअप',
      'protectedLogin': 'सुरक्षित लॉगिन',
      'readyToExpand': 'आगे बढ़ाने के लिए तैयार',
      'showPassword': 'पासवर्ड दिखाएँ',
      'hidePassword': 'पासवर्ड छिपाएँ',
      'workspaceAccess': 'वर्कस्पेस एक्सेस',
      'secureWorkspaceAccess': 'सुरक्षित वर्कस्पेस एक्सेस',
      'authFooter': '© 2024 Equinox Corporate. Architectural Clarity.',
      'mail': 'मेल',
      'compose': 'लिखें',
      'connectGmail': 'Gmail कनेक्ट करें',
      'disconnect': 'डिस्कनेक्ट',
      'gmailConnected': 'Gmail जुड़ा हुआ है',
      'connectGmailToLoadMail': 'मेल लोड करने के लिए Gmail कनेक्ट करें',
      'searchMailbox': 'खोजें',
      'connectGmailToOpenMailbox': 'अपना मेलबॉक्स खोलने के लिए Gmail कनेक्ट करें',
      'mailboxConnectionSubtitle': 'कनेक्ट होने के बाद Inbox, Sent, Drafts, Starred, Spam और Trash यहाँ दिखेंगे।',
      'noDraftsFound': 'कोई ड्राफ्ट नहीं मिला',
      'savedDraftsAppearHere': 'सहेजे गए ड्राफ्ट यहाँ और Gmail Drafts में दिखेंगे।',
      'noDraftMatchesSearch': 'आपकी खोज से कोई ड्राफ्ट मेल नहीं खाया।',
      'noMailFound': 'कोई मेल नहीं मिला',
      'mailFolderEmpty': 'यह Gmail फोल्डर खाली है या इसमें हाल के थ्रेड नहीं हैं।',
      'noThreadMatchesSearch': 'इस मेलबॉक्स में आपकी खोज से कोई थ्रेड मेल नहीं खाया।',
      'loadMore': 'और लोड करें',
      'loadingText': 'लोड हो रहा है...',
      'draft': 'ड्राफ्ट',
      'noRecipientYet': 'अभी कोई प्राप्तकर्ता नहीं',
      'toLabel': 'प्रति',
      'noParticipants': 'कोई प्रतिभागी नहीं',
      'messagesShort': 'संदेश',
      'close': 'बंद करें',
      'send': 'भेजें',
      'saveDraft': 'ड्राफ्ट सहेजें',
      'saving': 'सहेजा जा रहा है...',
      'sending': 'भेजा जा रहा है...',
      'generate': 'बनाएँ',
      'generating': 'बनाया जा रहा है...',
      'composeEmail': 'ईमेल लिखें',
      'composeEmailSubtitle': 'एक अच्छा ईमेल लिखें, फिर उसे Gmail में सहेजें या तुरंत भेजें।',
      'brief': 'संक्षेप',
      'draftBody': 'ड्राफ्ट सामग्री',
      'describeEmailPrompt': 'कृपया बताएं कि आप कौन सा ईमेल लिखना चाहते हैं',
      'generateOrTypeEmailFirst': 'पहले ईमेल का मसौदा बनाएं या टाइप करें',
      'draftSavedToGmail': 'ड्राफ्ट Gmail में सहेजा गया',
      'emailSent': 'ईमेल भेज दिया गया',
      'failedLoadEmailAssistant': 'ईमेल सहायक लोड नहीं हो सका',
      'failedCreateGmailLink': 'Gmail कनेक्ट लिंक नहीं बनाया जा सका',
      'failedDisconnectGmail': 'Gmail डिस्कनेक्ट नहीं हो सका',
      'failedGenerateDraft': 'ड्राफ्ट नहीं बन सका',
      'failedSaveDraft': 'ड्राफ्ट सहेजा नहीं जा सका',
      'failedSendEmail': 'ईमेल भेजा नहीं जा सका',
      'openUrlCompleteConsent': 'इस URL को ब्राउज़र में खोलें, Gmail अनुमति पूरी करें, फिर वापस आकर रिफ्रेश दबाएँ।',
      'voiceLanguage': 'वॉइस भाषा',
      'autoDetect': 'स्वतः पहचान',
      'tapMicToSpeak': 'माइक दबाएँ और बोलना शुरू करें।',
      'listening': 'सुन रहा है...',
      'speechRecognized': 'बोली पहचान ली गई।',
      'readyToListenAgain': 'फिर से सुनने के लिए तैयार है।',
      'speechRecognitionUnavailable': 'इस डिवाइस पर स्पीच पहचान उपलब्ध नहीं है।',
      'listeningStopped': 'सुनना बंद किया गया।',
      'speakingBack': 'वापस बोल रहा है...',
      'clearText': 'साफ करें',
      'simpleVoiceAssistant': 'सरल वॉइस असिस्टेंट',
      'startListening': 'सुनना शुरू करें',
      'stopListening': 'सुनना बंद करें',
      'recognizedText': 'पहचाना गया पाठ',
      'speechAppearsHere': 'आपकी बोली यहाँ दिखाई देगी।',
      'speakAgain': 'फिर से बोलें',
      'rememberAnythingNaturally': 'कुछ भी याद रखें, आसानी से',
      'reminderHeroSubtitle': 'मैन्युअल रिमाइंडर बनाएं या AI को प्राकृतिक भाषा समझने दें, जैसे "हर शुक्रवार शाम 6 बजे रिपोर्ट भेजने की याद दिलाना"।',
      'aiReminder': 'AI रिमाइंडर',
      'aiReminderExample': 'उदाहरण: कल सुबह 9 बजे प्रिय को कॉल करने की याद दिलाना',
      'createWithAi': 'AI से बनाएं',
      'creating': 'बनाया जा रहा है...',
      'searchReminders': 'रिमाइंडर खोजें',
      'active': 'सक्रिय',
      'completed': 'पूर्ण',
      'all': 'सभी',
      'reminder': 'रिमाइंडर',
      'noRemindersYet': 'अभी यहाँ कोई रिमाइंडर नहीं है',
      'createReminderSubtitle': 'एक मैन्युअल बनाएं या AI के साथ वर्णन करें।',
      'testNotification': 'टेस्ट नोटिफिकेशन',
      'testNotificationSent': 'टेस्ट नोटिफिकेशन भेजा गया',
      'testNotificationFailed': 'टेस्ट नोटिफिकेशन विफल हुआ। नोटिफिकेशन और अलार्म अनुमति जांचें।',
      'createReminder': 'रिमाइंडर बनाएं',
      'editReminder': 'रिमाइंडर संपादित करें',
      'title': 'शीर्षक',
      'notes': 'नोट्स',
      'dueDateAndTime': 'देय तिथि और समय',
      'repeat': 'दोहराएँ',
      'doesNotRepeat': 'दोहराया नहीं जाता',
      'daily': 'रोज़ाना',
      'weekly': 'साप्ताहिक',
      'monthly': 'मासिक',
      'yearly': 'वार्षिक',
      'save': 'सहेजें',
      'titleRequired': 'शीर्षक आवश्यक है',
      'chooseFutureDateTime': 'भविष्य की तिथि और समय चुनें',
      'aiReminderCreatedScheduled': 'AI रिमाइंडर बनाया गया और नोटिफिकेशन शेड्यूल हुआ',
      'aiReminderCreatedNotScheduled': 'AI रिमाइंडर बनाया गया, लेकिन नोटिफिकेशन शेड्यूल नहीं हुआ',
      'reminderSavedScheduled': 'रिमाइंडर सहेजा गया और नोटिफिकेशन शेड्यूल हुआ',
      'reminderSavedNotScheduled': 'रिमाइंडर सहेजा गया, लेकिन नोटिफिकेशन शेड्यूल नहीं हुआ',
      'reminderCreatedNotificationFailed': 'रिमाइंडर सहेजा गया, लेकिन लोकल नोटिफिकेशन शेड्यूल नहीं हो सका',
      'deleteReminderQuestion': 'रिमाइंडर हटाएँ?',
      'deleteReminderBody': 'यह स्थायी रूप से हटा देगा',
      'due': 'देय',
      'oneTime': 'एक बार',
      'localAlert': 'लोकल अलर्ट',
      'complete': 'पूर्ण करें',
      'edit': 'संपादित करें',
    },
    'es': {
      'appTitle': 'Asistente de IA',
      'dashboard': 'Panel',
      'language': 'Idioma',
      'theme': 'Tema',
      'systemDefault': 'Predeterminado del sistema',
      'english': 'Ingles',
      'hindi': 'Hindi',
      'spanish': 'Espanol',
      'tamil': 'Tamil',
      'light': 'Claro',
      'dark': 'Oscuro',
      'refresh': 'Actualizar',
      'logout': 'Cerrar sesion',
      'newChat': 'Nuevo chat',
      'recentConversations': 'Conversaciones recientes',
      'searchConversations': 'Buscar conversaciones y mensajes',
      'search': 'Buscar',
      'clear': 'Limpiar',
      'smartReminders': 'Recordatorios inteligentes',
      'voiceAssistant': 'Asistente de voz',
      'manageModules': 'Administrar modulos',
      'startConversation': 'Iniciar una conversacion',
      'welcomeBack': 'Bienvenido de nuevo',
      'signInSubtitle': 'Inicia sesion para continuar con tu cuenta.',
      'signIn': 'Iniciar sesion',
      'enterDetails': 'Ingresa tus datos a continuacion.',
      'email': 'Correo',
      'password': 'Contrasena',
      'login': 'Acceder',
      'createAccount': 'Crear cuenta',
      'createYourAccount': 'Crea tu cuenta',
      'registerSubtitle': 'Comienza con una cuenta simple. Puedes agregar mas funciones despues.',
      'register': 'Registrarse',
      'organization': 'Organizacion',
      'fullName': 'Nombre completo',
      'backToLogin': 'Volver al acceso',
      'chat': 'Chat',
      'renameConversation': 'Cambiar nombre de la conversacion',
      'deleteConversation': 'Eliminar conversacion',
      'regenerateLastResponse': 'Regenerar ultima respuesta',
      'contextMemoryOn': 'La memoria de contexto esta activada: las respuestas usan el historial reciente.',
      'thinking': 'Pensando...',
      'regeneratingResponse': 'Regenerando respuesta...',
      'updatingEditedMessage': 'Actualizando mensaje editado...',
      'editResend': 'Editar y reenviar',
      'regenerate': 'Regenerar',
      'typeMessage': 'Escribe un mensaje...',
      'openIntegrations': 'Abrir integraciones',
      'controlCenter': 'Centro de control',
      'dashboardSubtitle': 'Un panel enfocado para conversaciones, actividad y los modulos que agregues despues.',
      'conversationsCount': 'Conversaciones',
      'latestUpdate': 'Ultima actualizacion',
      'status': 'Estado',
      'ready': 'Listo',
      'latestEmpty': 'Aun no hay actividad',
      'conversationActionSubtitle': 'Abre un espacio limpio para tu siguiente solicitud.',
      'modulesSubtitle': 'Conecta y organiza las capacidades del producto.',
      'remindersSubtitle': 'Crea recordatorios manuales o con IA con repeticion.',
      'voiceAssistantSubtitle': 'Habla, lee el texto y escuchalo.',
      'openConversationSemantic': 'Abrir',
      'updatedPrefix': 'Actualizado',
      'untitledConversation': 'Conversacion sin titulo',
      'deleteConversationQuestion': 'Eliminar conversacion?',
      'deleteConversationBody': 'Esto eliminara permanentemente',
      'cancel': 'Cancelar',
      'delete': 'Eliminar',
      'conversationDeleted': 'Conversacion eliminada',
      'failedLoadConversations': 'No se pudieron cargar las conversaciones',
      'failedDeleteConversation': 'No se pudo eliminar la conversacion',
      'noConversationsYet': 'Aun no hay conversaciones',
      'emptyConversationSubtitle': 'Crea tu primera conversacion y aparecera aqui.',
      'tryAgain': 'Intentar de nuevo',
      'loginFailed': 'Error de inicio de sesion',
      'registrationFailed': 'Error de registro',
      'emailRequired': 'El correo es obligatorio',
      'enterValidEmail': 'Ingresa un correo valido',
      'passwordRequired': 'La contrasena es obligatoria',
      'passwordMinLength': 'La contrasena debe tener al menos 6 caracteres',
      'requiredSuffix': 'es obligatorio',
      'organizationName': 'Nombre de la organizacion',
      'fullNameOptional': 'Nombre completo (opcional)',
      'passwordMin6Label': 'Contrasena (minimo 6 caracteres)',
      'secureAccess': 'Acceso seguro',
      'fastSignIn': 'Acceso rapido',
      'crossDeviceReady': 'Listo en varios dispositivos',
      'accountSetup': 'Configuracion de cuenta',
      'protectedLogin': 'Acceso protegido',
      'readyToExpand': 'Listo para ampliar',
      'showPassword': 'Mostrar contrasena',
      'hidePassword': 'Ocultar contrasena',
      'workspaceAccess': 'ACCESO AL ESPACIO DE TRABAJO',
      'secureWorkspaceAccess': 'Acceso seguro al espacio de trabajo',
      'authFooter': '© 2024 Equinox Corporate. Claridad arquitectonica.',
      'mail': 'Correo',
      'compose': 'Redactar',
      'connectGmail': 'Conectar Gmail',
      'disconnect': 'Desconectar',
      'gmailConnected': 'Gmail conectado',
      'connectGmailToLoadMail': 'Conecta Gmail para cargar el correo',
      'searchMailbox': 'Buscar',
      'connectGmailToOpenMailbox': 'Conecta Gmail para abrir tu buzon',
      'mailboxConnectionSubtitle': 'Bandeja de entrada, Enviados, Borradores, Destacados, Spam y Papelera apareceran aqui despues de conectar.',
      'noDraftsFound': 'No se encontraron borradores',
      'savedDraftsAppearHere': 'Los borradores guardados apareceran aqui y en Gmail Drafts.',
      'noDraftMatchesSearch': 'Ningun borrador coincide con tu busqueda.',
      'noMailFound': 'No se encontro correo',
      'mailFolderEmpty': 'Esta carpeta de Gmail esta vacia o no tiene hilos recientes.',
      'noThreadMatchesSearch': 'Ningun hilo coincide con tu busqueda en este buzon.',
      'loadMore': 'Cargar mas',
      'loadingText': 'Cargando...',
      'draft': 'Borrador',
      'noRecipientYet': 'Aun no hay destinatario',
      'toLabel': 'Para',
      'noParticipants': 'Sin participantes',
      'messagesShort': 'msgs',
      'close': 'Cerrar',
      'send': 'Enviar',
      'saveDraft': 'Guardar borrador',
      'saving': 'Guardando...',
      'sending': 'Enviando...',
      'generate': 'Generar',
      'generating': 'Generando...',
      'composeEmail': 'Redactar correo',
      'composeEmailSubtitle': 'Escribe un correo pulido y luego guardalo en Gmail o envialo de inmediato.',
      'brief': 'Resumen',
      'draftBody': 'Cuerpo del borrador',
      'describeEmailPrompt': 'Describe el correo que quieres escribir',
      'generateOrTypeEmailFirst': 'Primero genera o escribe el cuerpo del correo',
      'draftSavedToGmail': 'Borrador guardado en Gmail',
      'emailSent': 'Correo enviado',
      'failedLoadEmailAssistant': 'No se pudo cargar el asistente de correo',
      'failedCreateGmailLink': 'No se pudo crear el enlace de conexion de Gmail',
      'failedDisconnectGmail': 'No se pudo desconectar Gmail',
      'failedGenerateDraft': 'No se pudo generar el borrador',
      'failedSaveDraft': 'No se pudo guardar el borrador',
      'failedSendEmail': 'No se pudo enviar el correo',
      'openUrlCompleteConsent': 'Abre esta URL en un navegador, completa el consentimiento de Gmail y luego vuelve y toca Actualizar.',
      'voiceLanguage': 'Idioma de voz',
      'autoDetect': 'Deteccion automatica',
      'tapMicToSpeak': 'Toca el microfono y empieza a hablar.',
      'listening': 'Escuchando...',
      'speechRecognized': 'Voz reconocida.',
      'readyToListenAgain': 'Listo para escuchar de nuevo.',
      'speechRecognitionUnavailable': 'El reconocimiento de voz no esta disponible en este dispositivo.',
      'listeningStopped': 'Escucha detenida.',
      'speakingBack': 'Repitiendo en voz alta...',
      'clearText': 'Limpiar',
      'simpleVoiceAssistant': 'Asistente de voz simple',
      'startListening': 'Empezar a escuchar',
      'stopListening': 'Detener escucha',
      'recognizedText': 'Texto reconocido',
      'speechAppearsHere': 'Tu voz aparecera aqui.',
      'speakAgain': 'Hablar otra vez',
      'rememberAnythingNaturally': 'Recuerda cualquier cosa, de forma natural',
      'reminderHeroSubtitle': 'Crea recordatorios manuales o deja que la IA entienda lenguaje natural como "recuerdame cada viernes a las 6pm enviar el informe".',
      'aiReminder': 'Recordatorio con IA',
      'aiReminderExample': 'Ejemplo: recuerdame manana a las 9am llamar a Priya',
      'createWithAi': 'Crear con IA',
      'creating': 'Creando...',
      'searchReminders': 'Buscar recordatorios',
      'active': 'Activo',
      'completed': 'Completado',
      'all': 'Todos',
      'reminder': 'Recordatorio',
      'noRemindersYet': 'Aun no hay recordatorios aqui',
      'createReminderSubtitle': 'Crea uno manualmente o describelo con IA.',
      'testNotification': 'Notificacion de prueba',
      'testNotificationSent': 'Notificacion de prueba enviada',
      'testNotificationFailed': 'La notificacion de prueba fallo. Revisa los permisos de notificacion y alarma.',
      'failedLoadReminders': 'No se pudieron cargar los recordatorios',
      'failedCreateReminderWithAi': 'No se pudo crear el recordatorio con IA',
      'failedSaveReminder': 'No se pudo guardar el recordatorio',
      'failedCompleteReminder': 'No se pudo completar el recordatorio',
      'failedDeleteReminder': 'No se pudo eliminar el recordatorio',
      'createReminder': 'Crear recordatorio',
      'editReminder': 'Editar recordatorio',
      'title': 'Titulo',
      'notes': 'Notas',
      'dueDateAndTime': 'Fecha y hora',
      'repeat': 'Repetir',
      'doesNotRepeat': 'No se repite',
      'daily': 'Diario',
      'weekly': 'Semanal',
      'monthly': 'Mensual',
      'yearly': 'Anual',
      'save': 'Guardar',
      'titleRequired': 'El titulo es obligatorio',
      'chooseFutureDateTime': 'Elige una fecha y hora futuras',
      'aiReminderCreatedScheduled': 'Recordatorio con IA creado y notificacion programada',
      'aiReminderCreatedNotScheduled': 'Recordatorio con IA creado, pero la notificacion no se programo',
      'reminderSavedScheduled': 'Recordatorio guardado y notificacion programada',
      'reminderSavedNotScheduled': 'Recordatorio guardado, pero la notificacion no se programo',
      'reminderCreatedNotificationFailed': 'El recordatorio se guardo, pero no se pudo programar la notificacion local',
      'deleteReminderQuestion': 'Eliminar recordatorio?',
      'deleteReminderBody': 'Esto eliminara permanentemente',
      'due': 'Vence',
      'oneTime': 'Una vez',
      'localAlert': 'Alerta local',
      'complete': 'Completar',
      'edit': 'Editar',
    },
    'ta': {
      'appTitle': 'ஏஐ உதவியாளர்',
      'dashboard': 'டாஷ்போர்டு',
      'language': 'மொழி',
      'theme': 'தீம்',
      'systemDefault': 'கணினி இயல்புநிலை',
      'english': 'ஆங்கிலம்',
      'hindi': 'இந்தி',
      'spanish': 'ஸ்பானிஷ்',
      'tamil': 'தமிழ்',
      'light': 'ஒளிரும்',
      'dark': 'இருண்ட',
      'refresh': 'புதுப்பிக்கவும்',
      'logout': 'வெளியேறு',
      'newChat': 'புதிய அரட்டை',
      'recentConversations': 'சமீபத்திய உரையாடல்கள்',
      'searchConversations': 'உரையாடல்கள் மற்றும் செய்திகளை தேடுங்கள்',
      'search': 'தேடு',
      'clear': 'அழி',
      'smartReminders': 'ஸ்மார்ட் நினைவூட்டல்கள்',
      'voiceAssistant': 'குரல் உதவியாளர்',
      'manageModules': 'மொடியூல்களை நிர்வகிக்கவும்',
      'startConversation': 'உரையாடலை தொடங்கவும்',
      'welcomeBack': 'மீண்டும் வரவேற்கிறோம்',
      'signInSubtitle': 'உங்கள் கணக்கை தொடர உள்நுழைக.',
      'signIn': 'உள்நுழை',
      'enterDetails': 'கீழே உங்கள் விவரங்களை உள்ளிடவும்.',
      'email': 'மின்னஞ்சல்',
      'password': 'கடவுச்சொல்',
      'login': 'உள்நுழைவு',
      'createAccount': 'கணக்கை உருவாக்கு',
      'createYourAccount': 'உங்கள் கணக்கை உருவாக்குங்கள்',
      'registerSubtitle': 'எளிய கணக்குடன் தொடங்குங்கள். பிறகு மேலும் அம்சங்களை சேர்க்கலாம்.',
      'register': 'பதிவு செய்',
      'organization': 'நிறுவனம்',
      'fullName': 'முழு பெயர்',
      'backToLogin': 'உள்நுழைவு பக்கத்திற்கு திரும்பு',
      'chat': 'அரட்டை',
      'renameConversation': 'உரையாடலின் பெயரை மாற்று',
      'deleteConversation': 'உரையாடலை நீக்கு',
      'regenerateLastResponse': 'கடைசி பதிலை மீண்டும் உருவாக்கு',
      'contextMemoryOn': 'சூழல் நினைவகம் செயல்பாட்டில் உள்ளது: பதில்கள் சமீபத்திய வரலாற்றைப் பயன்படுத்தும்.',
      'thinking': 'சிந்திக்கிறது...',
      'regeneratingResponse': 'பதிலை மீண்டும் உருவாக்குகிறது...',
      'updatingEditedMessage': 'திருத்திய செய்தியை புதுப்பிக்கிறது...',
      'editResend': 'திருத்தி மீண்டும் அனுப்பு',
      'regenerate': 'மீண்டும் உருவாக்கு',
      'typeMessage': 'செய்தியை தட்டச்சிடுங்கள்...',
      'openIntegrations': 'இணைப்புகளை திறக்கவும்',
      'controlCenter': 'கட்டுப்பாட்டு மையம்',
      'dashboardSubtitle': 'உரையாடல்கள், செயல்பாடு மற்றும் நீங்கள் சேர்க்கும் மொடியூல்களுக்கு ஒரு கவனமான டாஷ்போர்டு.',
      'conversationsCount': 'உரையாடல்கள்',
      'latestUpdate': 'சமீபத்திய புதுப்பிப்பு',
      'status': 'நிலை',
      'ready': 'தயார்',
      'latestEmpty': 'இன்னும் செயல்பாடு இல்லை',
      'conversationActionSubtitle': 'உங்கள் அடுத்த கோரிக்கைக்கு சுத்தமான இடத்தை திறக்கவும்.',
      'modulesSubtitle': 'தயாரிப்பு திறன்களை இணைத்து ஒழுங்குபடுத்து.',
      'remindersSubtitle': 'மீளுருவாக்கத்துடன் கைமுறை அல்லது ஏஐ நினைவூட்டல்களை உருவாக்குங்கள்.',
      'voiceAssistantSubtitle': 'பேசுங்கள், உரையை படியுங்கள், அதை மீண்டும் கேளுங்கள்.',
      'openConversationSemantic': 'திற',
      'updatedPrefix': 'புதுப்பிக்கப்பட்டது',
      'untitledConversation': 'தலைப்பில்லா உரையாடல்',
      'deleteConversationQuestion': 'உரையாடலை நீக்கவா?',
      'deleteConversationBody': 'இது நிரந்தரமாக நீக்கும்',
      'cancel': 'ரத்து செய்',
      'delete': 'நீக்கு',
      'conversationDeleted': 'உரையாடல் நீக்கப்பட்டது',
      'failedLoadConversations': 'உரையாடல்களை ஏற்ற முடியவில்லை',
      'failedDeleteConversation': 'உரையாடலை நீக்க முடியவில்லை',
      'noConversationsYet': 'இன்னும் உரையாடல்கள் இல்லை',
      'emptyConversationSubtitle': 'உங்கள் முதல் உரையாடலை உருவாக்குங்கள்; அது இங்கே தோன்றும்.',
      'tryAgain': 'மீண்டும் முயற்சி செய்',
      'loginFailed': 'உள்நுழைவு தோல்வியடைந்தது',
      'registrationFailed': 'பதிவு தோல்வியடைந்தது',
      'emailRequired': 'மின்னஞ்சல் அவசியம்',
      'enterValidEmail': 'செல்லுபடியாகும் மின்னஞ்சலை உள்ளிடவும்',
      'passwordRequired': 'கடவுச்சொல் அவசியம்',
      'passwordMinLength': 'கடவுச்சொல் குறைந்தது 6 எழுத்துகள் இருக்க வேண்டும்',
      'requiredSuffix': 'அவசியம்',
      'organizationName': 'நிறுவனத்தின் பெயர்',
      'fullNameOptional': 'முழு பெயர் (விருப்பம்)',
      'passwordMin6Label': 'கடவுச்சொல் (குறைந்தது 6 எழுத்துகள்)',
      'secureAccess': 'பாதுகாப்பான அணுகல்',
      'fastSignIn': 'வேகமான உள்நுழைவு',
      'crossDeviceReady': 'பல சாதனங்களுக்கு தயாராக',
      'accountSetup': 'கணக்கு அமைப்பு',
      'protectedLogin': 'பாதுகாக்கப்பட்ட உள்நுழைவு',
      'readyToExpand': 'விரிவாக்கத்துக்கு தயாராக',
      'showPassword': 'கடவுச்சொல்லை காட்டு',
      'hidePassword': 'கடவுச்சொல்லை மறை',
      'workspaceAccess': 'பணியிட அணுகல்',
      'secureWorkspaceAccess': 'பாதுகாப்பான பணியிட அணுகல்',
      'authFooter': '© 2024 Equinox Corporate. கட்டிடத் தெளிவு.',
      'mail': 'மின்னஞ்சல்',
      'compose': 'எழுது',
      'connectGmail': 'Gmail இணை',
      'disconnect': 'இணைப்பை நீக்கு',
      'gmailConnected': 'Gmail இணைக்கப்பட்டது',
      'connectGmailToLoadMail': 'மின்னஞ்சலை ஏற்ற Gmail ஐ இணைக்கவும்',
      'searchMailbox': 'தேடு',
      'connectGmailToOpenMailbox': 'உங்கள் மெயில் பெட்டியை திறக்க Gmail ஐ இணைக்கவும்',
      'mailboxConnectionSubtitle': 'இணைத்த பிறகு Inbox, Sent, Drafts, Starred, Spam மற்றும் Trash இங்கே தோன்றும்.',
      'noDraftsFound': 'வரைவு எதுவும் இல்லை',
      'savedDraftsAppearHere': 'சேமிக்கப்பட்ட வரைவு மின்னஞ்சல்கள் இங்கேவும் Gmail Drafts இலும் தோன்றும்.',
      'noDraftMatchesSearch': 'உங்கள் தேடலுக்கு பொருந்தும் வரைவு இல்லை.',
      'noMailFound': 'மின்னஞ்சல் எதுவும் இல்லை',
      'mailFolderEmpty': 'இந்த Gmail கோப்புறை காலியாக உள்ளது அல்லது சமீபத்திய திரெட்கள் இல்லை.',
      'noThreadMatchesSearch': 'இந்த மெயில் பெட்டியில் உங்கள் தேடலுக்கு பொருந்தும் திரெட் இல்லை.',
      'loadMore': 'மேலும் ஏற்று',
      'loadingText': 'ஏற்றுகிறது...',
      'draft': 'வரைவு',
      'noRecipientYet': 'இன்னும் பெறுநர் இல்லை',
      'toLabel': 'பெறுநர்',
      'noParticipants': 'பங்கேற்பாளர்கள் இல்லை',
      'messagesShort': 'செய்திகள்',
      'close': 'மூடு',
      'send': 'அனுப்பு',
      'saveDraft': 'வரைவை சேமி',
      'saving': 'சேமிக்கிறது...',
      'sending': 'அனுப்புகிறது...',
      'generate': 'உருவாக்கு',
      'generating': 'உருவாக்குகிறது...',
      'composeEmail': 'மின்னஞ்சல் எழுது',
      'composeEmailSubtitle': 'ஒரு நன்றான மின்னஞ்சலை எழுதுங்கள்; பின்னர் அதை Gmail இல் சேமிக்கவும் அல்லது உடனே அனுப்பவும்.',
      'brief': 'சுருக்கம்',
      'draftBody': 'வரைவு உட்பொருள்',
      'describeEmailPrompt': 'நீங்கள் எழுத வேண்டிய மின்னஞ்சலை விவரிக்கவும்',
      'generateOrTypeEmailFirst': 'முதலில் மின்னஞ்சல் உட்பொருளை உருவாக்கவும் அல்லது தட்டச்சிடவும்',
      'draftSavedToGmail': 'வரைவு Gmail இல் சேமிக்கப்பட்டது',
      'emailSent': 'மின்னஞ்சல் அனுப்பப்பட்டது',
      'failedLoadEmailAssistant': 'மின்னஞ்சல் உதவியாளரை ஏற்ற முடியவில்லை',
      'failedCreateGmailLink': 'Gmail இணைப்பு இணைப்பை உருவாக்க முடியவில்லை',
      'failedDisconnectGmail': 'Gmail இணைப்பை நீக்க முடியவில்லை',
      'failedGenerateDraft': 'வரைவை உருவாக்க முடியவில்லை',
      'failedSaveDraft': 'வரைவை சேமிக்க முடியவில்லை',
      'failedSendEmail': 'மின்னஞ்சலை அனுப்ப முடியவில்லை',
      'openUrlCompleteConsent': 'இந்த URL ஐ உலாவியில் திறந்து Gmail அனுமதியை முடித்து, பிறகு திரும்பி புதுப்பிக்கவும்.',
      'voiceLanguage': 'குரல் மொழி',
      'autoDetect': 'தானியங்கி கண்டறிதல்',
      'tapMicToSpeak': 'மைக்ரோஃபோனை தட்டி பேச ஆரம்பிக்கவும்.',
      'listening': 'கேட்கிறது...',
      'speechRecognized': 'குரல் அறியப்பட்டது.',
      'readyToListenAgain': 'மீண்டும் கேட்க தயாராக உள்ளது.',
      'speechRecognitionUnavailable': 'இந்த சாதனத்தில் குரல் அடையாளம் கிடைக்கவில்லை.',
      'listeningStopped': 'கேட்பு நிறுத்தப்பட்டது.',
      'speakingBack': 'திரும்ப பேசுகிறது...',
      'clearText': 'அழி',
      'simpleVoiceAssistant': 'எளிய குரல் உதவியாளர்',
      'startListening': 'கேட்க தொடங்கு',
      'stopListening': 'கேட்பதை நிறுத்து',
      'recognizedText': 'அறியப்பட்ட உரை',
      'speechAppearsHere': 'உங்கள் குரல் இங்கே தோன்றும்.',
      'speakAgain': 'மீண்டும் பேசு',
      'rememberAnythingNaturally': 'எதை வேண்டுமானாலும் இயல்பாக நினைவில் கொள்',
      'reminderHeroSubtitle': 'கைமுறை நினைவூட்டல்களை உருவாக்குங்கள் அல்லது "ஒவ்வொரு வெள்ளிக்கிழமையும் மாலை 6 மணிக்கு அறிக்கையை அனுப்ப நினைவூட்டு" போன்ற இயல்பான மொழியை ஏஐ புரிந்துகொள்ளட்டும்.',
      'aiReminder': 'ஏஐ நினைவூட்டல்',
      'aiReminderExample': 'உதாரணம்: நாளை காலை 9 மணிக்கு பிரியாவை அழைக்க நினைவூட்டு',
      'createWithAi': 'ஏஐ மூலம் உருவாக்கு',
      'creating': 'உருவாக்குகிறது...',
      'searchReminders': 'நினைவூட்டல்களை தேடு',
      'active': 'செயலில்',
      'completed': 'முடிந்தது',
      'all': 'அனைத்தும்',
      'reminder': 'நினைவூட்டல்',
      'noRemindersYet': 'இங்கே இன்னும் நினைவூட்டல்கள் இல்லை',
      'createReminderSubtitle': 'ஒன்றை கைமுறையாக உருவாக்கவும் அல்லது ஏஐ மூலம் விவரிக்கவும்.',
      'testNotification': 'சோதனை அறிவிப்பு',
      'testNotificationSent': 'சோதனை அறிவிப்பு அனுப்பப்பட்டது',
      'testNotificationFailed': 'சோதனை அறிவிப்பு தோல்வியடைந்தது. அறிவிப்பு மற்றும் அலாரம் அனுமதிகளை சரிபார்க்கவும்.',
      'failedLoadReminders': 'நினைவூட்டல்களை ஏற்ற முடியவில்லை',
      'failedCreateReminderWithAi': 'ஏஐ மூலம் நினைவூட்டலை உருவாக்க முடியவில்லை',
      'failedSaveReminder': 'நினைவூட்டலை சேமிக்க முடியவில்லை',
      'failedCompleteReminder': 'நினைவூட்டலை முடிக்க முடியவில்லை',
      'failedDeleteReminder': 'நினைவூட்டலை நீக்க முடியவில்லை',
      'createReminder': 'நினைவூட்டலை உருவாக்கு',
      'editReminder': 'நினைவூட்டலை திருத்து',
      'title': 'தலைப்பு',
      'notes': 'குறிப்புகள்',
      'dueDateAndTime': 'தேதி மற்றும் நேரம்',
      'repeat': 'மீளச்செய்',
      'doesNotRepeat': 'மீண்டும் செய்யாது',
      'daily': 'தினமும்',
      'weekly': 'வாரந்தோறும்',
      'monthly': 'மாதந்தோறும்',
      'yearly': 'ஆண்டுதோறும்',
      'save': 'சேமி',
      'titleRequired': 'தலைப்பு அவசியம்',
      'chooseFutureDateTime': 'எதிர்கால தேதி மற்றும் நேரத்தை தேர்வு செய்யவும்',
      'aiReminderCreatedScheduled': 'ஏஐ நினைவூட்டல் உருவாக்கப்பட்டு அறிவிப்பு திட்டமிடப்பட்டது',
      'aiReminderCreatedNotScheduled': 'ஏஐ நினைவூட்டல் உருவாக்கப்பட்டது, ஆனால் அறிவிப்பு திட்டமிடப்படவில்லை',
      'reminderSavedScheduled': 'நினைவூட்டல் சேமிக்கப்பட்டு அறிவிப்பு திட்டமிடப்பட்டது',
      'reminderSavedNotScheduled': 'நினைவூட்டல் சேமிக்கப்பட்டது, ஆனால் அறிவிப்பு திட்டமிடப்படவில்லை',
      'reminderCreatedNotificationFailed': 'நினைவூட்டல் சேமிக்கப்பட்டது, ஆனால் உள்ளூர் அறிவிப்பை திட்டமிட முடியவில்லை',
      'deleteReminderQuestion': 'நினைவூட்டலை நீக்கவா?',
      'deleteReminderBody': 'இது நிரந்தரமாக நீக்கும்',
      'due': 'நேரம்',
      'oneTime': 'ஒருமுறை',
      'localAlert': 'உள்ளூர் எச்சரிக்கை',
      'complete': 'முடி',
      'edit': 'திருத்து',
    },
  };

  String _t(String key) {
    final table = _values[_code] ?? _values['en']!;
    return table[key] ?? _values['en']![key] ?? key;
  }

  String get appTitle => _t('appTitle');
  String get dashboard => _t('dashboard');
  String get language => _t('language');
  String get theme => _t('theme');
  String get systemDefault => _t('systemDefault');
  String get english => _t('english');
  String get hindi => _t('hindi');
  String get spanish => _t('spanish');
  String get tamil => _t('tamil');
  String get light => _t('light');
  String get dark => _t('dark');
  String get refresh => _t('refresh');
  String get logout => _t('logout');
  String get newChat => _t('newChat');
  String get recentConversations => _t('recentConversations');
  String get searchConversations => _t('searchConversations');
  String get search => _t('search');
  String get clear => _t('clear');
  String get smartReminders => _t('smartReminders');
  String get voiceAssistant => _t('voiceAssistant');
  String get translation => _t('translation');
  String get manageModules => _t('manageModules');
  String get startConversation => _t('startConversation');
  String get conversationalOnboarding => _t('conversationalOnboarding');
  String get onboardingTitle => _t('onboardingTitle');
  String get onboardingSubtitle => _t('onboardingSubtitle');
  String get skipForNow => _t('skipForNow');
  String get onboardingWelcome => _t('onboardingWelcome');
  String get onboardingRoleQuestion => _t('onboardingRoleQuestion');
  String get onboardingRoleHint => _t('onboardingRoleHint');
  String get onboardingGoalQuestion => _t('onboardingGoalQuestion');
  String get onboardingGoalHint => _t('onboardingGoalHint');
  String get onboardingExperienceQuestion => _t('onboardingExperienceQuestion');
  String get onboardingPrioritiesQuestion => _t('onboardingPrioritiesQuestion');
  String get onboardingContinue => _t('onboardingContinue');
  String get onboardingGeneratePlan => _t('onboardingGeneratePlan');
  String get onboardingPreparingPlan => _t('onboardingPreparingPlan');
  String get onboardingPlanReady => _t('onboardingPlanReady');
  String get onboardingProfileSummary => _t('onboardingProfileSummary');
  String get roleLabel => _t('roleLabel');
  String get goalLabel => _t('goalLabel');
  String get prioritiesLabel => _t('prioritiesLabel');
  String get finishSetup => _t('finishSetup');
  String get onboardingError => _t('onboardingError');
  String get experienceBeginner => _t('experienceBeginner');
  String get experienceIntermediate => _t('experienceIntermediate');
  String get experienceAdvanced => _t('experienceAdvanced');
  String get welcomeBack => _t('welcomeBack');
  String get signInSubtitle => _t('signInSubtitle');
  String get signIn => _t('signIn');
  String get enterDetails => _t('enterDetails');
  String get email => _t('email');
  String get password => _t('password');
  String get login => _t('login');
  String get createAccount => _t('createAccount');
  String get createYourAccount => _t('createYourAccount');
  String get registerSubtitle => _t('registerSubtitle');
  String get register => _t('register');
  String get organization => _t('organization');
  String get fullName => _t('fullName');
  String get backToLogin => _t('backToLogin');
  String get chat => _t('chat');
  String get renameConversation => _t('renameConversation');
  String get deleteConversation => _t('deleteConversation');
  String get regenerateLastResponse => _t('regenerateLastResponse');
  String get contextMemoryOn => _t('contextMemoryOn');
  String get thinking => _t('thinking');
  String get regeneratingResponse => _t('regeneratingResponse');
  String get updatingEditedMessage => _t('updatingEditedMessage');
  String get editResend => _t('editResend');
  String get regenerate => _t('regenerate');
  String get typeMessage => _t('typeMessage');
  String get openIntegrations => _t('openIntegrations');
  String get controlCenter => _t('controlCenter');
  String get dashboardSubtitle => _t('dashboardSubtitle');
  String get conversationsCount => _t('conversationsCount');
  String get latestUpdate => _t('latestUpdate');
  String get status => _t('status');
  String get ready => _t('ready');
  String get latestEmpty => _t('latestEmpty');
  String get conversationActionSubtitle => _t('conversationActionSubtitle');
  String get modulesSubtitle => _t('modulesSubtitle');
  String get remindersSubtitle => _t('remindersSubtitle');
  String get voiceAssistantSubtitle => _t('voiceAssistantSubtitle');
  String get favoritesDashboard => _t('favoritesDashboard');
  String get favoritesSubtitle => _t('favoritesSubtitle');
  String get noFavoritesYet => _t('noFavoritesYet');
  String get savedPrompt => _t('savedPrompt');
  String get savedResponse => _t('savedResponse');
  String get pinToFavorites => _t('pinToFavorites');
  String get unpinFromFavorites => _t('unpinFromFavorites');
  String get removeFavorite => _t('removeFavorite');
  String get favoriteRemoved => _t('favoriteRemoved');
  String get failedRemoveFavorite => _t('failedRemoveFavorite');
  String get failedUpdateFavorite => _t('failedUpdateFavorite');
  String get openConversationSemantic => _t('openConversationSemantic');
  String get updatedPrefix => _t('updatedPrefix');
  String get untitledConversation => _t('untitledConversation');
  String get deleteConversationQuestion => _t('deleteConversationQuestion');
  String get deleteConversationBody => _t('deleteConversationBody');
  String get cancel => _t('cancel');
  String get delete => _t('delete');
  String get conversationDeleted => _t('conversationDeleted');
  String get failedLoadConversations => _t('failedLoadConversations');
  String get failedDeleteConversation => _t('failedDeleteConversation');
  String get noConversationsYet => _t('noConversationsYet');
  String get emptyConversationSubtitle => _t('emptyConversationSubtitle');
  String get tryAgain => _t('tryAgain');
  String get loginFailed => _t('loginFailed');
  String get registrationFailed => _t('registrationFailed');
  String get emailRequired => _t('emailRequired');
  String get enterValidEmail => _t('enterValidEmail');
  String get passwordRequired => _t('passwordRequired');
  String get passwordMinLength => _t('passwordMinLength');
  String get requiredSuffix => _t('requiredSuffix');
  String get organizationName => _t('organizationName');
  String get fullNameOptional => _t('fullNameOptional');
  String get passwordMin6Label => _t('passwordMin6Label');
  String get secureAccess => _t('secureAccess');
  String get fastSignIn => _t('fastSignIn');
  String get crossDeviceReady => _t('crossDeviceReady');
  String get accountSetup => _t('accountSetup');
  String get protectedLogin => _t('protectedLogin');
  String get readyToExpand => _t('readyToExpand');
  String get showPassword => _t('showPassword');
  String get hidePassword => _t('hidePassword');
  String get workspaceAccess => _t('workspaceAccess');
  String get secureWorkspaceAccess => _t('secureWorkspaceAccess');
  String get authFooter => _t('authFooter');
  String get mail => _t('mail');
  String get compose => _t('compose');
  String get connectGmail => _t('connectGmail');
  String get disconnect => _t('disconnect');
  String get gmailConnected => _t('gmailConnected');
  String get connectGmailToLoadMail => _t('connectGmailToLoadMail');
  String get searchMailbox => _t('searchMailbox');
  String get connectGmailToOpenMailbox => _t('connectGmailToOpenMailbox');
  String get mailboxConnectionSubtitle => _t('mailboxConnectionSubtitle');
  String get noDraftsFound => _t('noDraftsFound');
  String get savedDraftsAppearHere => _t('savedDraftsAppearHere');
  String get noDraftMatchesSearch => _t('noDraftMatchesSearch');
  String get noMailFound => _t('noMailFound');
  String get mailFolderEmpty => _t('mailFolderEmpty');
  String get noThreadMatchesSearch => _t('noThreadMatchesSearch');
  String get loadMore => _t('loadMore');
  String get loadingText => _t('loadingText');
  String get draft => _t('draft');
  String get noRecipientYet => _t('noRecipientYet');
  String get toLabel => _t('toLabel');
  String get noParticipants => _t('noParticipants');
  String get messagesShort => _t('messagesShort');
  String get close => _t('close');
  String get send => _t('send');
  String get saveDraft => _t('saveDraft');
  String get saving => _t('saving');
  String get sending => _t('sending');
  String get generate => _t('generate');
  String get generating => _t('generating');
  String get composeEmail => _t('composeEmail');
  String get composeEmailSubtitle => _t('composeEmailSubtitle');
  String get brief => _t('brief');
  String get draftBody => _t('draftBody');
  String get describeEmailPrompt => _t('describeEmailPrompt');
  String get generateOrTypeEmailFirst => _t('generateOrTypeEmailFirst');
  String get draftSavedToGmail => _t('draftSavedToGmail');
  String get emailSent => _t('emailSent');
  String get failedLoadEmailAssistant => _t('failedLoadEmailAssistant');
  String get failedCreateGmailLink => _t('failedCreateGmailLink');
  String get failedDisconnectGmail => _t('failedDisconnectGmail');
  String get failedGenerateDraft => _t('failedGenerateDraft');
  String get failedSaveDraft => _t('failedSaveDraft');
  String get failedSendEmail => _t('failedSendEmail');
  String get openUrlCompleteConsent => _t('openUrlCompleteConsent');
  String get voiceLanguage => _t('voiceLanguage');
  String get autoDetect => _t('autoDetect');
  String get tapMicToSpeak => _t('tapMicToSpeak');
  String get listening => _t('listening');
  String get speechRecognized => _t('speechRecognized');
  String get readyToListenAgain => _t('readyToListenAgain');
  String get speechRecognitionUnavailable => _t('speechRecognitionUnavailable');
  String get listeningStopped => _t('listeningStopped');
  String get speakingBack => _t('speakingBack');
  String get clearText => _t('clearText');
  String get simpleVoiceAssistant => _t('simpleVoiceAssistant');
  String get startListening => _t('startListening');
  String get stopListening => _t('stopListening');
  String get recognizedText => _t('recognizedText');
  String get speechAppearsHere => _t('speechAppearsHere');
  String get speakAgain => _t('speakAgain');
  String get rememberAnythingNaturally => _t('rememberAnythingNaturally');
  String get reminderHeroSubtitle => _t('reminderHeroSubtitle');
  String get aiReminder => _t('aiReminder');
  String get aiReminderExample => _t('aiReminderExample');
  String get createWithAi => _t('createWithAi');
  String get creating => _t('creating');
  String get searchReminders => _t('searchReminders');
  String get active => _t('active');
  String get completed => _t('completed');
  String get all => _t('all');
  String get reminder => _t('reminder');
  String get noRemindersYet => _t('noRemindersYet');
  String get createReminderSubtitle => _t('createReminderSubtitle');
  String get testNotification => _t('testNotification');
  String get testNotificationSent => _t('testNotificationSent');
  String get testNotificationFailed => _t('testNotificationFailed');
  String get smartNotifications => _t('smartNotifications');
  String get smartNotificationsSubtitle => _t('smartNotificationsSubtitle');
  String get dailySummaryAutomation => _t('dailySummaryAutomation');
  String get dailySummaryAt => _t('dailySummaryAt');
  String get overdueNudgeAutomation => _t('overdueNudgeAutomation');
  String get smartNotificationSettingsSaved => _t('smartNotificationSettingsSaved');
  String get smartNotificationAutoSummarySent => _t('smartNotificationAutoSummarySent');
  String get smartNotificationAutoNudgeSent => _t('smartNotificationAutoNudgeSent');
  String get smartSummary => _t('smartSummary');
  String get sendSmartSummary => _t('sendSmartSummary');
  String get smartSummarySent => _t('smartSummarySent');
  String get missedReminderNudge => _t('missedReminderNudge');
  String get sendMissedReminderNudge => _t('sendMissedReminderNudge');
  String get missedReminderNudgeSent => _t('missedReminderNudgeSent');
  String get noMissedReminders => _t('noMissedReminders');
  String get noUpcomingReminders => _t('noUpcomingReminders');
  String get failedSendSmartNotification => _t('failedSendSmartNotification');
  String get dueToday => _t('dueToday');
  String get overdue => _t('overdue');
  String get upNext => _t('upNext');
  String get failedLoadReminders => _t('failedLoadReminders');
  String get failedCreateReminderWithAi => _t('failedCreateReminderWithAi');
  String get failedSaveReminder => _t('failedSaveReminder');
  String get failedCompleteReminder => _t('failedCompleteReminder');
  String get failedDeleteReminder => _t('failedDeleteReminder');
  String get createReminder => _t('createReminder');
  String get editReminder => _t('editReminder');
  String get title => _t('title');
  String get notes => _t('notes');
  String get dueDateAndTime => _t('dueDateAndTime');
  String get repeat => _t('repeat');
  String get doesNotRepeat => _t('doesNotRepeat');
  String get daily => _t('daily');
  String get weekly => _t('weekly');
  String get monthly => _t('monthly');
  String get yearly => _t('yearly');
  String get save => _t('save');
  String get titleRequired => _t('titleRequired');
  String get chooseFutureDateTime => _t('chooseFutureDateTime');
  String get aiReminderCreatedScheduled => _t('aiReminderCreatedScheduled');
  String get aiReminderCreatedNotScheduled => _t('aiReminderCreatedNotScheduled');
  String get reminderSavedScheduled => _t('reminderSavedScheduled');
  String get reminderSavedNotScheduled => _t('reminderSavedNotScheduled');
  String get reminderCreatedNotificationFailed => _t('reminderCreatedNotificationFailed');
  String get deleteReminderQuestion => _t('deleteReminderQuestion');
  String get deleteReminderBody => _t('deleteReminderBody');
  String get due => _t('due');
  String get oneTime => _t('oneTime');
  String get localAlert => _t('localAlert');
  String get complete => _t('complete');
  String get edit => _t('edit');
}
