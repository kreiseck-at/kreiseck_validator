import 'dart:convert';
import 'dart:io';

import 'package:kreiseck_validator/kreiseck_validator.dart';
import 'package:test/test.dart';

Country? _country(String? s) => s == null ? null : Country.fromIso2(s);

MacNotation _notation(String? s) => switch (s) {
      'hyphen' => MacNotation.hyphen,
      'dot' => MacNotation.dot,
      'bare' => MacNotation.bare,
      _ => MacNotation.colon,
    };

String? _codeOf(ValidationResult r) =>
    r is Invalid ? r.issues.first.code.name : null;

void _check(
  String name,
  Map<String, Object?> c,
  ValidationResult Function() validate,
  String Function() format,
) {
  final input = c['input'];
  test('$name: $input', () {
    final r = validate();
    if (c.containsKey('isValid')) {
      expect(r is Valid, c['isValid'], reason: 'isValid for $input');
    }
    if (c.containsKey('code')) {
      expect(_codeOf(r), c['code'], reason: 'code for $input');
    }
    if (c.containsKey('normalized')) {
      expect((r as Valid).normalized, c['normalized']);
    }
    if (c.containsKey('format')) {
      expect(format(), c['format']);
    }
  });
}

List<Map<String, Object?>> _load(String file) =>
    (jsonDecode(File('test/vectors/$file').readAsStringSync()) as List)
        .cast<Map<String, Object?>>();

String _descriptorField(FieldDescriptor d, String key) => switch (key) {
      'keyboard' => d.keyboard.name,
      'capitalization' => d.capitalization.name,
      _ => throw ArgumentError(key),
    };

FieldDescriptor _descriptorFor(String type, Map<String, Object?> o) =>
    switch (type) {
      'imei' => Imei.fieldDescriptor(allowSv: o['allowSv'] as bool? ?? false),
      'iccid' => Iccid.fieldDescriptor(),
      'voucher_code' => VoucherCode.fieldDescriptor(),
      'birth_date' => BirthDate.fieldDescriptor(),
      'vin' => Vin.fieldDescriptor(),
      'iban' => Iban.fieldDescriptor(country: o['country'] as String?),
      'credit_card' => CreditCard.fieldDescriptor(),
      'mac_address' => MacAddress.fieldDescriptor(
          notation: _notation(o['notation'] as String?),
          upperCase: o['upperCase'] as bool? ?? false,
        ),
      'postal_code' => PostalCode.fieldDescriptor(country: o['country'] as String?),
      'license_plate' =>
        LicensePlate.fieldDescriptor(country: o['country'] as String?),
      'phone' => Phone.fieldDescriptor(country: _country(o['country'] as String?)),
      'bic' => Bic.fieldDescriptor(),
      'gtin' => Gtin.fieldDescriptor(),
      'vat_id' => VatId.fieldDescriptor(country: o['country'] as String?),
      'social_security' =>
        SocialSecurityNumber.fieldDescriptor(country: o['country'] as String?),
      'company_register' =>
        CompanyRegister.fieldDescriptor(country: o['country'] as String?),
      'tax_number' =>
        TaxNumber.fieldDescriptor(country: o['country'] as String?),
      'email' => Email.fieldDescriptor(),
      'url' => Url.fieldDescriptor(),
      'host' => Host.fieldDescriptor(),
      _ => throw ArgumentError('unknown type $type'),
    };

String _partialFor(String type, String input, Map<String, Object?> o) =>
    switch (type) {
      'imei' =>
        Imei.formatPartial(input, allowSv: o['allowSv'] as bool? ?? false),
      'iccid' => Iccid.formatPartial(input),
      'voucher_code' => VoucherCode.formatPartial(input),
      'birth_date' => BirthDate.formatPartial(input),
      'vin' => Vin.formatPartial(input),
      'iban' => Iban.formatPartial(input, country: o['country'] as String?),
      'credit_card' => CreditCard.formatPartial(input),
      'mac_address' => MacAddress.formatPartial(
          input,
          notation: _notation(o['notation'] as String?),
          upperCase: o['upperCase'] as bool? ?? false,
        ),
      'postal_code' =>
        PostalCode.formatPartial(input, country: o['country'] as String?),
      'license_plate' =>
        LicensePlate.formatPartial(input, country: o['country'] as String?),
      'phone' =>
        Phone.formatPartial(input, country: _country(o['country'] as String?)),
      'bic' => Bic.formatPartial(input),
      'gtin' => Gtin.formatPartial(input),
      'vat_id' => VatId.formatPartial(input, country: o['country'] as String?),
      'social_security' => SocialSecurityNumber.formatPartial(input,
          country: o['country'] as String?),
      'company_register' => CompanyRegister.formatPartial(input,
          country: o['country'] as String?),
      'tax_number' =>
        TaxNumber.formatPartial(input, country: o['country'] as String?),
      'email' => Email.formatPartial(input),
      'url' => Url.formatPartial(input),
      'host' => Host.formatPartial(input),
      _ => throw ArgumentError('unknown type $type'),
    };

void main() {
  group('bic', () {
    for (final c in _load('bic.json')) {
      final input = c['input']! as String;
      _check('bic', c, () => Bic.validate(input), () => Bic.format(input));
      if (c.containsKey('parse')) {
        test('bic parse: $input', () {
          final info = Bic.parse(input)!;
          final p = c['parse']! as Map<String, Object?>;
          if (p.containsKey('institution')) {
            expect(info.institution, p['institution']);
          }
          if (p.containsKey('country')) expect(info.country, p['country']);
          if (p.containsKey('location')) expect(info.location, p['location']);
          if (p.containsKey('branch')) expect(info.branch, p['branch']);
          if (p.containsKey('kind')) expect(info.kind.name, p['kind']);
        });
      }
    }
  });

  group('gtin', () {
    for (final c in _load('gtin.json')) {
      final input = c['input']! as String;
      _check('gtin', c, () => Gtin.validate(input), () => Gtin.format(input));
      if (c.containsKey('parse')) {
        test('gtin parse: $input', () {
          final info = Gtin.parse(input)!;
          final p = c['parse']! as Map<String, Object?>;
          expect(info.length, p['length']);
          expect(info.checkDigit, p['checkDigit']);
          expect(info.gtin14, p['gtin14']);
        });
      }
    }
  });

  group('tax_number', () {
    for (final c in _load('tax_number.json')) {
      final input = c['input']! as String;
      final country = c['country']! as String;
      final state = c['state'] as String?;
      _check('tax_number', c,
          () => TaxNumber.validate(input, country: country, state: state),
          () => TaxNumber.format(input, country: country, state: state));
      if (c.containsKey('parse')) {
        test('tax_number parse: $input', () {
          final info =
              TaxNumber.parse(input, country: country, state: state)!;
          final p = c['parse']! as Map<String, Object?>;
          expect(info.office, p['office']);
          expect(info.number, p['number']);
          expect(info.checkDigit, p['checkDigit']);
        });
      }
    }
  });

  group('social_security', () {
    for (final c in _load('social_security.json')) {
      final input = c['input']! as String;
      final country = c['country']! as String;
      _check('social_security', c,
          () => SocialSecurityNumber.validate(input, country: country),
          () => SocialSecurityNumber.format(input, country: country));
      if (c.containsKey('parse')) {
        test('social_security parse: $input', () {
          final info = SocialSecurityNumber.parse(input, country: country)!;
          final p = c['parse']! as Map<String, Object?>;
          expect(info.serial, p['serial']);
          expect(info.checkDigit, p['checkDigit']);
          final b = p['birthDate'] as Map<String, Object?>?;
          if (b == null) {
            expect(info.birthDate, isNull);
          } else {
            expect(info.birthDate!.day, b['day']);
            expect(info.birthDate!.month, b['month']);
            expect(info.birthDate!.twoDigitYear, b['twoDigitYear']);
          }
        });
      }
    }
  });

  group('company_register', () {
    for (final c in _load('company_register.json')) {
      final input = c['input']! as String;
      final country = c['country']! as String;
      _check('company_register', c,
          () => CompanyRegister.validate(input, country: country),
          () => CompanyRegister.format(input, country: country));
      if (c.containsKey('parse')) {
        test('company_register parse: $input', () {
          final info = CompanyRegister.parse(input, country: country)!;
          final p = c['parse']! as Map<String, Object?>;
          expect(info.number, p['number']);
          expect(info.checkChar, p['checkChar']);
        });
      }
    }
  });

  group('vat_id', () {
    for (final c in _load('vat_id.json')) {
      final input = c['input']! as String;
      final country = c['country'] as String?;
      _check('vat_id', c, () => VatId.validate(input, country: country),
          () => VatId.format(input, country: country));
      if (c.containsKey('parse')) {
        test('vat_id parse: $input', () {
          final info = VatId.parse(input, country: country)!;
          final p = c['parse']! as Map<String, Object?>;
          if (p.containsKey('country')) expect(info.country, p['country']);
          if (p.containsKey('prefix')) expect(info.prefix, p['prefix']);
          if (p.containsKey('number')) expect(info.number, p['number']);
          if (p.containsKey('subtype')) expect(info.subtype.name, p['subtype']);
        });
      }
    }
  });

  group('credit_card', () {
    for (final c in _load('credit_card.json')) {
      final input = c['input']! as String;
      _check('credit_card', c, () => CreditCard.validate(input),
          () => CreditCard.format(input));
    }
  });

  group('iban', () {
    for (final c in _load('iban.json')) {
      final input = c['input']! as String;
      _check('iban', c, () => Iban.validate(input), () => Iban.format(input));
      if (c.containsKey('parse')) {
        test('iban parse: $input', () {
          final info = Iban.parse(input)!;
          final p = c['parse']! as Map<String, Object?>;
          expect(info.country.iso2, p['country']);
          expect(info.checkDigits, p['checkDigits']);
          expect(info.bankCode, p['bankCode']);
          expect(info.branchCode, p['branchCode']);
          expect(info.accountNumber, p['accountNumber']);
          expect(info.bankName, p['bankName']);
          expect(info.bic, p['bic']);
        });
      }
    }
  });

  group('imei', () {
    for (final c in _load('imei.json')) {
      final input = c['input']! as String;
      final allowSv = c['allowSv'] as bool? ?? false;
      _check('imei', c, () => Imei.validate(input, allowSv: allowSv),
          () => Imei.format(input, allowSv: allowSv));
      if (c.containsKey('parse')) {
        test('imei parse: $input', () {
          final info = Imei.parse(input, allowSv: allowSv)!;
          final p = c['parse']! as Map<String, Object?>;
          expect(info.tac, p['tac']);
          expect(info.serialNumber, p['serialNumber']);
          expect(info.checkDigit, p['checkDigit']);
          expect(info.reportingBodyIdentifier, p['reportingBodyIdentifier']);
          expect(info.softwareVersion, p['softwareVersion']);
        });
      }
    }
  });

  group('voucher_code', () {
    for (final c in _load('voucher_code.json')) {
      final input = c['input']! as String;
      _check('voucher_code', c, () => VoucherCode.validate(input),
          () => VoucherCode.format(input));
    }
  });

  group('birth_date', () {
    for (final c in _load('birth_date.json')) {
      final input = c['input']! as String;
      final today =
          ((c['options'] as Map?)?.cast<String, Object?>() ?? {})['today']
              as String?;
      _check('birth_date', c, () => BirthDate.validate(input, today: today),
          () => BirthDate.format(input, today: today));
    }
  });

  group('small_business_id', () {
    for (final c in _load('small_business_id.json')) {
      final input = c['input']! as String;
      _check('small_business_id', c, () => SmallBusinessId.validate(input),
          () => SmallBusinessId.normalize(input));
      if (c['isValid'] == true) {
        test('small_business_id country: $input', () {
          expect(SmallBusinessId.country(input), c['country']);
        });
      }
    }
  });

  group('gender', () {
    for (final c in _load('gender.json')) {
      final input = c['input']! as String;
      _check('gender', c, () => Gender.validate(input),
          () => Gender.normalize(input));
    }
  });

  group('iccid', () {
    for (final c in _load('iccid.json')) {
      final input = c['input']! as String;
      _check(
          'iccid', c, () => Iccid.validate(input), () => Iccid.format(input));
      if (c.containsKey('parse')) {
        test('iccid parse: $input', () {
          final info = Iccid.parse(input)!;
          final p = c['parse']! as Map<String, Object?>;
          expect(info.mii, p['mii']);
          expect(info.country?.iso2, p['country']);
          expect(info.issuerIdentifier, p['issuerIdentifier']);
          expect(info.checkDigit, p['checkDigit']);
        });
      }
    }
  });

  group('mac_address', () {
    for (final c in _load('mac.json')) {
      final input = c['input']! as String;
      final notation = _notation(c['notation'] as String?);
      final upperCase = c['upperCase'] as bool? ?? false;
      _check(
          'mac_address',
          c,
          () => MacAddress.validate(input),
          () => MacAddress.format(input,
              notation: notation, upperCase: upperCase));
      if (c.containsKey('parse')) {
        test('mac_address parse: $input', () {
          final info = MacAddress.parse(input)!;
          final p = c['parse']! as Map<String, Object?>;
          if (p.containsKey('oui')) expect(info.oui, p['oui']);
          if (p.containsKey('nic')) expect(info.nic, p['nic']);
          if (p.containsKey('isUnicast')) {
            expect(info.isUnicast, p['isUnicast']);
          }
          if (p.containsKey('isMulticast')) {
            expect(info.isMulticast, p['isMulticast']);
          }
          if (p.containsKey('isUniversal')) {
            expect(info.isUniversal, p['isUniversal']);
          }
          if (p.containsKey('isLocal')) expect(info.isLocal, p['isLocal']);
          if (p.containsKey('type')) expect(info.type.name, p['type']);
        });
      }
    }
  });

  group('vin', () {
    for (final c in _load('vin.json')) {
      final input = c['input']! as String;
      _check('vin', c, () => Vin.validate(input), () => Vin.format(input));
      if (c.containsKey('parse')) {
        test('vin parse: $input', () {
          final info = Vin.parse(input)!;
          final p = c['parse']! as Map<String, Object?>;
          if (p.containsKey('wmi')) expect(info.wmi, p['wmi']);
          if (p.containsKey('vds')) expect(info.vds, p['vds']);
          if (p.containsKey('vis')) expect(info.vis, p['vis']);
          if (p.containsKey('checkDigit')) {
            expect(info.checkDigit, p['checkDigit']);
          }
          if (p.containsKey('checkDigitValid')) {
            expect(info.checkDigitValid, p['checkDigitValid']);
          }
          if (p.containsKey('modelYear')) expect(info.modelYear, p['modelYear']);
          if (p.containsKey('plantCode')) expect(info.plantCode, p['plantCode']);
        });
      }
    }
  });

  group('license_plate', () {
    for (final c in _load('license_plate.json')) {
      final input = c['input']! as String;
      final country = c['country'] as String?;
      _check(
          'license_plate',
          c,
          () => LicensePlate.validate(input, country: country),
          () => LicensePlate.format(input, country: country));
      if (c.containsKey('parse')) {
        test('license_plate parse: $input', () {
          final info = LicensePlate.parse(input, country: country)!;
          final p = c['parse']! as Map<String, Object?>;
          expect(info.country, p['country']);
          expect(info.districtCode, p['districtCode']);
          expect(info.region, p['region']);
          expect(info.serial, p['serial']);
          expect(info.type.name, p['type']);
        });
      }
    }
  });

  group('postal_code', () {
    for (final c in _load('postal_code.json')) {
      final input = c['input']! as String;
      final country = c['country']! as String;
      _check(
          'postal_code',
          c,
          () => PostalCode.validate(input, country: country),
          () => PostalCode.format(input, country: country));
      if (c.containsKey('parse')) {
        test('postal_code parse: $input', () {
          final info = PostalCode.parse(input, country: country)!;
          final p = c['parse']! as Map<String, Object?>;
          expect(info.country, p['country']);
          expect(info.code, p['code']);
        });
      }
    }
  });

  group('url', () {
    for (final c in _load('url.json')) {
      final input = c['input']! as String;
      final o = (c['options'] as Map<String, Object?>?) ?? const {};
      ValidationResult urlValidate() => c['webhook'] == true
          ? Url.webhook(input)
          : Url.validate(
              input,
              requireProtocol: o['requireProtocol'] as bool? ?? false,
              protocols: (o['protocols'] as List?)?.cast<String>(),
              allowCredentials: o['allowCredentials'] as bool? ?? true,
              allowLocalhost: o['allowLocalhost'] as bool? ?? true,
            );
      _check('url', c, urlValidate, () => Url.format(input));
    }
  });

  group('host', () {
    for (final c in _load('host.json')) {
      final input = c['input']! as String;
      _check('host', c, () => Host.validate(input), () => Host.format(input));
      if (c.containsKey('parse')) {
        test('host parse: $input', () {
          final info = Host.parse(input)!;
          final p = c['parse']! as Map<String, Object?>;
          if (p.containsKey('host')) expect(info.host, p['host']);
          if (p.containsKey('type')) expect(info.type.name, p['type']);
          if (p.containsKey('port')) expect(info.port, p['port']);
          if (p.containsKey('hasPort')) expect(info.hasPort, p['hasPort']);
        });
      }
    }
  });

  group('email', () {
    for (final c in _load('email.json')) {
      final input = c['input']! as String;
      _check('email', c, () => Email.validate(input), () => input);
    }
  });

  group('phone', () {
    for (final c in _load('phone.json')) {
      final input = c['input']! as String;
      final country = _country(c['country'] as String?);
      final international = c['international'] as bool? ?? true;
      _check(
          'phone',
          c,
          () => Phone.validate(input, country: country),
          () => Phone.format(input,
              country: country, international: international));
      if (c.containsKey('type')) {
        test('phone type: $input', () {
          expect(Phone.type(input, country: country).name, c['type']);
        });
      }
    }
  });

  group('phone_global', () {
    for (final c in _load('phone_global.json')) {
      final input = c['input']! as String;
      final country = _country(c['country'] as String?);
      final international = c['international'] as bool? ?? true;
      _check(
          'phone_global',
          c,
          () => Phone.validate(input, country: country),
          () => Phone.format(input,
              country: country, international: international));
    }
  });

  group('field_descriptor', () {
    for (final c in _load('field_descriptor.json')) {
      final type = c['type']! as String;
      final options = (c['options'] as Map?)?.cast<String, Object?>() ?? {};
      test('field_descriptor $type ${jsonEncode(options)}', () {
        final d = _descriptorFor(type, options);
        expect(_descriptorField(d, 'keyboard'), c['keyboard']);
        expect(d.autofill?.name, c['autofill']);
        expect(_descriptorField(d, 'capitalization'), c['capitalization']);
        expect(d.maxLength, c['maxLength']);
        expect(d.example, c['example']);
        expect(d.allowedChars, c['allowedChars']);
      });
    }
  });

  group('format_partial', () {
    for (final c in _load('format_partial.json')) {
      final type = c['type']! as String;
      final input = c['input']! as String;
      final options = (c['options'] as Map?)?.cast<String, Object?>() ?? {};
      test('format_partial $type: "$input"', () {
        final once = _partialFor(type, input, options);
        expect(once, c['output']);
        // Idempotence, checked for every type on every vector: re-running
        // the formatter on its own output must change nothing, or a field
        // re-formatting on each keystroke would oscillate.
        expect(_partialFor(type, once, options), once,
            reason: '$type is not idempotent on "$once"');
      });
    }
  });
}
