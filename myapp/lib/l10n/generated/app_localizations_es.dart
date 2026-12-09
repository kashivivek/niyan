// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appTitle => 'Niyan';

  @override
  String welcomeUser(String name) {
    return '¡Bienvenido, $name!';
  }

  @override
  String get portfolioSubtitle =>
      'Esto es lo que está pasando hoy con tu cartera.';

  @override
  String get upcomingRents7Days => 'Alquileres próximos (7 días)';

  @override
  String get allCaughtUp => '¡Todo al día!';

  @override
  String get noUpcomingRentPayments => 'No hay pagos de alquiler próximos.';

  @override
  String get markReceived => 'Marcar como recibido';

  @override
  String get selectDateReceivedForEach =>
      'Selecciona la fecha de recepción de cada pago:';

  @override
  String get confirm => 'Confirmar';

  @override
  String get cancel => 'Cancelar';

  @override
  String selected(int count) {
    return '$count seleccionados';
  }

  @override
  String paymentsRecordedSuccess(int count) {
    return '¡$count pago(s) registrado(s) correctamente!';
  }

  @override
  String get rent => 'Alquiler';

  @override
  String get overdue => 'Vencido';

  @override
  String get due => 'Pendiente';

  @override
  String get properties => 'Propiedades';

  @override
  String get occupancy => 'Ocupación';

  @override
  String get pendingRents => 'Alquileres pendientes';

  @override
  String get collected => 'Cobrado';

  @override
  String get societyModeAvailable => 'Modo comunidad disponible';

  @override
  String get switchToManageSociety => 'Cambia para gestionar tu comunidad';

  @override
  String get switchButton => 'CAMBIAR';

  @override
  String get home => 'Inicio';

  @override
  String get tenants => 'Inquilinos';

  @override
  String get finance => 'Finanzas';

  @override
  String get alerts => 'Alertas';

  @override
  String get settings => 'Ajustes';

  @override
  String get noTenantsFound => 'No se encontraron inquilinos';

  @override
  String get addTenant => 'Añadir inquilino';

  @override
  String get assigned => 'Asignado';

  @override
  String get unassigned => 'Sin asignar';

  @override
  String get addProperty => 'Añadir propiedad';

  @override
  String get noPropertiesFound => 'Aún no has añadido propiedades.';

  @override
  String get addYourFirstProperty => 'Añade tu primera propiedad para empezar.';

  @override
  String get noNotifications => 'Sin notificaciones';

  @override
  String get allCaughtUpNotifications => '¡Estás al día!';

  @override
  String get applyRentIncrease => 'Aplicar aumento';

  @override
  String get dismiss => 'Descartar';

  @override
  String get editProfile => 'Editar perfil';

  @override
  String get profileInformation => 'Información del perfil';

  @override
  String get fullName => 'Nombre completo';

  @override
  String get emailAddress => 'Correo electrónico';

  @override
  String get saveChanges => 'Guardar cambios';

  @override
  String get profileUpdated => '¡Perfil actualizado correctamente!';

  @override
  String get pleaseEnterName => 'Introduce tu nombre';

  @override
  String get appSettings => 'Ajustes de la app';

  @override
  String get preferences => 'Preferencias';

  @override
  String get notificationSettings => 'Ajustes de notificaciones';

  @override
  String get accountAndSecurity => 'Cuenta y seguridad';

  @override
  String get accountSecurity => 'Seguridad de la cuenta';

  @override
  String get communityAndSociety => 'Comunidad';

  @override
  String get switchPropertyMode => 'Cambiar modo de propiedad';

  @override
  String get documentLibrary => 'Biblioteca de documentos';

  @override
  String get inviteNewMember => 'Invitar a un miembro';

  @override
  String get societySettings => 'Ajustes de la comunidad';

  @override
  String get support => 'Soporte';

  @override
  String get helpCenter => 'Centro de ayuda';

  @override
  String get reportAnIssue => 'Informar de un problema';

  @override
  String get logOut => 'CERRAR SESIÓN';

  @override
  String get appPreferences => 'Preferencias de la App';

  @override
  String get appearance => 'Apariencia';

  @override
  String get darkMode => 'Modo Oscuro';

  @override
  String get darkModeSubtitle => 'Activa el tema oscuro en toda la app';

  @override
  String get localization => 'Idioma y región';

  @override
  String get preferredCurrency => 'Moneda preferida';

  @override
  String currentCurrency(String symbol, String code) {
    return 'Actual: $symbol ($code)';
  }

  @override
  String get selectCurrency => 'Seleccionar moneda';

  @override
  String get appLanguage => 'Idioma de la App';

  @override
  String get selectLanguage => 'Seleccionar Idioma';

  @override
  String get enableNotifications => 'Activar notificaciones';

  @override
  String get receiveReminders => 'Recibe recordatorios de alquileres próximos';

  @override
  String get reminderTime => 'Hora del recordatorio';

  @override
  String get timezone => 'Zona horaria';

  @override
  String get frequency => 'Frecuencia';

  @override
  String get sendTestNotification => 'Enviar notificación de prueba';

  @override
  String get testNotificationSent => '¡Notificación de prueba enviada!';

  @override
  String get saveSettings => 'Guardar ajustes';

  @override
  String get notificationSettingsUpdated =>
      '¡Ajustes de notificaciones actualizados!';

  @override
  String get addTransactions => 'Añadir transacción';

  @override
  String get income => 'Ingreso';

  @override
  String get expense => 'Gasto';

  @override
  String get description => 'Descripción';

  @override
  String get amount => 'Importe';

  @override
  String get date => 'Fecha';

  @override
  String get month => 'Mes';

  @override
  String get noTransactions => 'No se encontraron transacciones';

  @override
  String get propertyName => 'Nombre de la propiedad';

  @override
  String get propertyAddress => 'Dirección de la propiedad';

  @override
  String get city => 'Ciudad';

  @override
  String get state => 'Estado / Provincia';

  @override
  String get units => 'Unidades';

  @override
  String get addUnit => 'Añadir unidad';

  @override
  String get unitNumber => 'Número de unidad';

  @override
  String get monthlyRent => 'Alquiler mensual';

  @override
  String get rentDueDate => 'Fecha de vencimiento del alquiler';

  @override
  String get vacant => 'Libre';

  @override
  String get occupied => 'Ocupada';

  @override
  String get tenantName => 'Nombre del inquilino';

  @override
  String get phoneNumber => 'Número de teléfono';

  @override
  String get moveInDate => 'Fecha de entrada';

  @override
  String get securityDeposit => 'Fianza';

  @override
  String get rentAmount => 'Importe del alquiler';

  @override
  String get annualIncrement => 'Aumento anual (%)';

  @override
  String get leaseEndDate => 'Fecha de fin del contrato';

  @override
  String get testNotificationTitle => 'Notificación de prueba';

  @override
  String get testNotificationBody =>
      'Esta es una notificación de prueba de Niyan Property Management.';

  @override
  String get language_en => 'English';

  @override
  String get language_hi => 'हिन्दी (Hindi)';

  @override
  String get language_mr => 'मराठी (Marathi)';

  @override
  String get rentals => 'Alquileres';

  @override
  String get reportsAndStatements => 'Informes y extractos';

  @override
  String get maintenanceLog => 'Registro de mantenimiento';

  @override
  String get allTransactions => 'Todas las transacciones';

  @override
  String get reports => 'Informes';

  @override
  String get netProfit => 'Beneficio neto';

  @override
  String get expenses => 'Gastos';

  @override
  String get outstandingDues => 'Pagos pendientes';

  @override
  String get depositsIn => 'Fianzas recibidas';

  @override
  String get depositsOut => 'Fianzas devueltas';

  @override
  String get incomeVsExpenses => 'Ingresos vs. gastos';

  @override
  String get incomeByCategory => 'Ingresos por categoría';

  @override
  String get expensesByCategory => 'Gastos por categoría';

  @override
  String get byProperty => 'Por propiedad';

  @override
  String get exportCsv => 'Exportar CSV';

  @override
  String get profitLossPdf => 'PDF de resultados';

  @override
  String get tenantStatements => 'Extractos de inquilinos';

  @override
  String get thisMonth => 'Este mes';

  @override
  String get lastMonth => 'Mes pasado';

  @override
  String get thisYear => 'Este año';

  @override
  String get lastYear => 'Año pasado';

  @override
  String get last12Months => 'Últimos 12 meses';

  @override
  String get customRange => 'Personalizado…';

  @override
  String get allProperties => 'Todas las propiedades';

  @override
  String get logTask => 'Registrar tarea';

  @override
  String get documents => 'Documentos';

  @override
  String get upload => 'Subir';

  @override
  String get region => 'Región';

  @override
  String get upiIdForRent => 'ID de UPI para pagos de alquiler';

  @override
  String get rentFrequency => 'Frecuencia del alquiler';

  @override
  String get weekly => 'Semanal';

  @override
  String get fortnightly => 'Quincenal';

  @override
  String get monthly => 'Mensual';

  @override
  String get quarterly => 'Trimestral';

  @override
  String get yearly => 'Anual';

  @override
  String get leaseTermMonths => 'Duración del contrato (meses)';

  @override
  String get rentIncreasePercent => 'Aumento del alquiler %';

  @override
  String get tenancyStarted => 'Inicio del alquiler';

  @override
  String get leaseRenewal => 'Renovación del contrato';

  @override
  String get nextRentIncrease => 'Próximo aumento';

  @override
  String get accountAndData => 'Cuenta y datos';

  @override
  String get changePassword => 'Cambiar contraseña';

  @override
  String get exportMyData => 'Exportar mis datos';

  @override
  String get deleteAccount => 'Eliminar cuenta';
}
