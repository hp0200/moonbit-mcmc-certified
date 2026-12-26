///|
/// Generated from tools/reference_fixture.json; do not edit by hand.
fn reference_fixture_text() -> String {
  let text =
    #|{
    #|  "detmath": [
    #|    {
    #|      "abs_tol": 1e-15,
    #|      "function": "det_exp",
    #|      "input_bits": "C024000000000000",
    #|      "reference_math": {
    #|        "bits": "3F07CD79B5647C9B",
    #|        "kind": "finite"
    #|      },
    #|      "reference_numpy": {
    #|        "bits": "3F07CD79B5647C9B",
    #|        "kind": "finite"
    #|      },
    #|      "reference_scipy": {
    #|        "bits": "3F07CD79B5648000",
    #|        "kind": "finite"
    #|      },
    #|      "rel_tol": 1e-12
    #|    },
    #|    {
    #|      "abs_tol": 1e-15,
    #|      "function": "det_exp",
    #|      "input_bits": "BFF0000000000000",
    #|      "reference_math": {
    #|        "bits": "3FD78B56362CEF38",
    #|        "kind": "finite"
    #|      },
    #|      "reference_numpy": {
    #|        "bits": "3FD78B56362CEF38",
    #|        "kind": "finite"
    #|      },
    #|      "reference_scipy": {
    #|        "bits": "3FD78B56362CEF38",
    #|        "kind": "finite"
    #|      },
    #|      "rel_tol": 1e-12
    #|    },
    #|    {
    #|      "abs_tol": 1e-15,
    #|      "function": "det_exp",
    #|      "input_bits": "0000000000000000",
    #|      "reference_math": {
    #|        "bits": "3FF0000000000000",
    #|        "kind": "finite"
    #|      },
    #|      "reference_numpy": {
    #|        "bits": "3FF0000000000000",
    #|        "kind": "finite"
    #|      },
    #|      "reference_scipy": {
    #|        "bits": "3FF0000000000000",
    #|        "kind": "finite"
    #|      },
    #|      "rel_tol": 1e-12
    #|    },
    #|    {
    #|      "abs_tol": 1e-15,
    #|      "function": "det_exp",
    #|      "input_bits": "3FF0000000000000",
    #|      "reference_math": {
    #|        "bits": "4005BF0A8B145769",
    #|        "kind": "finite"
    #|      },
    #|      "reference_numpy": {
    #|        "bits": "4005BF0A8B145769",
    #|        "kind": "finite"
    #|      },
    #|      "reference_scipy": {
    #|        "bits": "4005BF0A8B145769",
    #|        "kind": "finite"
    #|      },
    #|      "rel_tol": 1e-12
    #|    },
    #|    {
    #|      "abs_tol": 1e-15,
    #|      "function": "det_exp",
    #|      "input_bits": "3FF8000000000000",
    #|      "reference_math": {
    #|        "bits": "4011ED3FE64FC541",
    #|        "kind": "finite"
    #|      },
    #|      "reference_numpy": {
    #|        "bits": "4011ED3FE64FC541",
    #|        "kind": "finite"
    #|      },
    #|      "reference_scipy": {
    #|        "bits": "4011ED3FE64FC541",
    #|        "kind": "finite"
    #|      },
    #|      "rel_tol": 1e-12
    #|    },
    #|    {
    #|      "abs_tol": 1e-15,
    #|      "function": "det_exp",
    #|      "input_bits": "4004000000000000",
    #|      "reference_math": {
    #|        "bits": "40285D6FD931E0BB",
    #|        "kind": "finite"
    #|      },
    #|      "reference_numpy": {
    #|        "bits": "40285D6FD931E0BB",
    #|        "kind": "finite"
    #|      },
    #|      "reference_scipy": {
    #|        "bits": "40285D6FD931E0BB",
    #|        "kind": "finite"
    #|      },
    #|      "rel_tol": 1e-12
    #|    },
    #|    {
    #|      "abs_tol": 1e-15,
    #|      "function": "det_exp",
    #|      "input_bits": "4024000000000000",
    #|      "reference_math": {
    #|        "bits": "40D5829DCF950560",
    #|        "kind": "finite"
    #|      },
    #|      "reference_numpy": {
    #|        "bits": "40D5829DCF950560",
    #|        "kind": "finite"
    #|      },
    #|      "reference_scipy": {
    #|        "bits": "40D5829DCF950560",
    #|        "kind": "finite"
    #|      },
    #|      "rel_tol": 1e-12
    #|    },
    #|    {
    #|      "abs_tol": 1e-15,
    #|      "function": "det_exp",
    #|      "input_bits": "4085E00000000000",
    #|      "reference_math": {
    #|        "bits": "7F0D945DF4F8EC8E",
    #|        "kind": "finite"
    #|      },
    #|      "reference_numpy": {
    #|        "bits": "7F0D945DF4F8EC8E",
    #|        "kind": "finite"
    #|      },
    #|      "reference_scipy": {
    #|        "bits": "7F0D945DF4F8EC8E",
    #|        "kind": "finite"
    #|      },
    #|      "rel_tol": 1e-12
    #|    },
    #|    {
    #|      "abs_tol": 1e-15,
    #|      "function": "det_exp",
    #|      "input_bits": "3FBF9ADD3739635F",
    #|      "reference_math": {
    #|        "bits": "3FF21A380E17CED3",
    #|        "kind": "finite"
    #|      },
    #|      "reference_numpy": {
    #|        "bits": "3FF21A380E17CED3",
    #|        "kind": "finite"
    #|      },
    #|      "reference_scipy": {
    #|        "bits": "3FF21A380E17CED3",
    #|        "kind": "finite"
    #|      },
    #|      "rel_tol": 1e-12
    #|    },
    #|    {
    #|      "abs_tol": 1e-14,
    #|      "function": "det_log",
    #|      "input_bits": "3FE0000000000000",
    #|      "reference_math": {
    #|        "bits": "BFE62E42FEFA39EF",
    #|        "kind": "finite"
    #|      },
    #|      "reference_numpy": {
    #|        "bits": "BFE62E42FEFA39EF",
    #|        "kind": "finite"
    #|      },
    #|      "reference_scipy": {
    #|        "bits": "BFE62E42FEFA39EF",
    #|        "kind": "finite"
    #|      },
    #|      "rel_tol": 1e-12
    #|    },
    #|    {
    #|      "abs_tol": 1e-14,
    #|      "function": "det_log",
    #|      "input_bits": "3FF0000000000000",
    #|      "reference_math": {
    #|        "bits": "0000000000000000",
    #|        "kind": "finite"
    #|      },
    #|      "reference_numpy": {
    #|        "bits": "0000000000000000",
    #|        "kind": "finite"
    #|      },
    #|      "reference_scipy": {
    #|        "bits": "0000000000000000",
    #|        "kind": "finite"
    #|      },
    #|      "rel_tol": 1e-12
    #|    },
    #|    {
    #|      "abs_tol": 1e-14,
    #|      "function": "det_log",
    #|      "input_bits": "4000000000000000",
    #|      "reference_math": {
    #|        "bits": "3FE62E42FEFA39EF",
    #|        "kind": "finite"
    #|      },
    #|      "reference_numpy": {
    #|        "bits": "3FE62E42FEFA39EF",
    #|        "kind": "finite"
    #|      },
    #|      "reference_scipy": {
    #|        "bits": "3FE62E42FEFA39EF",
    #|        "kind": "finite"
    #|      },
    #|      "rel_tol": 1e-12
    #|    },
    #|    {
    #|      "abs_tol": 1e-14,
    #|      "function": "det_log",
    #|      "input_bits": "4024000000000000",
    #|      "reference_math": {
    #|        "bits": "40026BB1BBB55516",
    #|        "kind": "finite"
    #|      },
    #|      "reference_numpy": {
    #|        "bits": "40026BB1BBB55516",
    #|        "kind": "finite"
    #|      },
    #|      "reference_scipy": {
    #|        "bits": "40026BB1BBB55516",
    #|        "kind": "finite"
    #|      },
    #|      "rel_tol": 1e-12
    #|    },
    #|    {
    #|      "abs_tol": 1e-14,
    #|      "function": "det_log",
    #|      "input_bits": "01A56E1FC2F8F359",
    #|      "reference_math": {
    #|        "bits": "C085963447F87FB5",
    #|        "kind": "finite"
    #|      },
    #|      "reference_numpy": {
    #|        "bits": "C085963447F87FB5",
    #|        "kind": "finite"
    #|      },
    #|      "reference_scipy": {
    #|        "bits": "C085963447F87FB5",
    #|        "kind": "finite"
    #|      },
    #|      "rel_tol": 1e-12
    #|    },
    #|    {
    #|      "abs_tol": 1e-14,
    #|      "function": "det_log",
    #|      "input_bits": "0000000000000001",
    #|      "reference_math": {
    #|        "bits": "C0874385446D71C3",
    #|        "kind": "finite"
    #|      },
    #|      "reference_numpy": {
    #|        "bits": "C0874385446D71C3",
    #|        "kind": "finite"
    #|      },
    #|      "reference_scipy": {
    #|        "bits": "C0874385446D71C3",
    #|        "kind": "finite"
    #|      },
    #|      "rel_tol": 1e-12
    #|    },
    #|    {
    #|      "abs_tol": 1e-15,
    #|      "function": "det_sqrt",
    #|      "input_bits": "3FD0000000000000",
    #|      "reference_math": {
    #|        "bits": "3FE0000000000000",
    #|        "kind": "finite"
    #|      },
    #|      "reference_numpy": {
    #|        "bits": "3FE0000000000000",
    #|        "kind": "finite"
    #|      },
    #|      "reference_scipy": {
    #|        "bits": "3FE0000000000000",
    #|        "kind": "finite"
    #|      },
    #|      "rel_tol": 1e-12
    #|    },
    #|    {
    #|      "abs_tol": 1e-15,
    #|      "function": "det_sqrt",
    #|      "input_bits": "4000000000000000",
    #|      "reference_math": {
    #|        "bits": "3FF6A09E667F3BCD",
    #|        "kind": "finite"
    #|      },
    #|      "reference_numpy": {
    #|        "bits": "3FF6A09E667F3BCD",
    #|        "kind": "finite"
    #|      },
    #|      "reference_scipy": {
    #|        "bits": "3FF6A09E667F3BCD",
    #|        "kind": "finite"
    #|      },
    #|      "rel_tol": 1e-12
    #|    },
    #|    {
    #|      "abs_tol": 1e-15,
    #|      "function": "det_sqrt",
    #|      "input_bits": "4008000000000000",
    #|      "reference_math": {
    #|        "bits": "3FFBB67AE8584CAA",
    #|        "kind": "finite"
    #|      },
    #|      "reference_numpy": {
    #|        "bits": "3FFBB67AE8584CAA",
    #|        "kind": "finite"
    #|      },
    #|      "reference_scipy": {
    #|        "bits": "3FFBB67AE8584CAA",
    #|        "kind": "finite"
    #|      },
    #|      "rel_tol": 1e-12
    #|    },
    #|    {
    #|      "abs_tol": 1e-15,
    #|      "function": "det_sqrt",
    #|      "input_bits": "7E37E43C8800759C",
    #|      "reference_math": {
    #|        "bits": "5F138D352E5096AF",
    #|        "kind": "finite"
    #|      },
    #|      "reference_numpy": {
    #|        "bits": "5F138D352E5096AF",
    #|        "kind": "finite"
    #|      },
    #|      "reference_scipy": {
    #|        "bits": "5F138D352E5096AF",
    #|        "kind": "finite"
    #|      },
    #|      "rel_tol": 1e-12
    #|    },
    #|    {
    #|      "abs_tol": 1e-15,
    #|      "function": "det_sqrt",
    #|      "input_bits": "0000000000000001",
    #|      "reference_math": {
    #|        "bits": "1E60000000000000",
    #|        "kind": "finite"
    #|      },
    #|      "reference_numpy": {
    #|        "bits": "1E60000000000000",
    #|        "kind": "finite"
    #|      },
    #|      "reference_scipy": {
    #|        "bits": "1E60000000000000",
    #|        "kind": "finite"
    #|      },
    #|      "rel_tol": 1e-12
    #|    }
    #|  ],
    #|  "detmath_special": [
    #|    {
    #|      "expected_kind": "nan",
    #|      "function": "det_exp",
    #|      "input_bits": "7FF8000000000000",
    #|      "source": "documented_project_contract"
    #|    },
    #|    {
    #|      "expected_kind": "pos_inf",
    #|      "function": "det_exp",
    #|      "input_bits": "7FF0000000000000",
    #|      "source": "documented_project_contract"
    #|    },
    #|    {
    #|      "expected_kind": "zero",
    #|      "function": "det_exp",
    #|      "input_bits": "FFF0000000000000",
    #|      "source": "documented_project_contract"
    #|    },
    #|    {
    #|      "expected_kind": "neg_inf",
    #|      "function": "det_log",
    #|      "input_bits": "0000000000000000",
    #|      "source": "documented_project_contract"
    #|    },
    #|    {
    #|      "expected_kind": "neg_inf",
    #|      "function": "det_log",
    #|      "input_bits": "8000000000000000",
    #|      "source": "documented_project_contract"
    #|    },
    #|    {
    #|      "expected_kind": "nan",
    #|      "function": "det_log",
    #|      "input_bits": "BFF0000000000000",
    #|      "source": "documented_project_contract"
    #|    },
    #|    {
    #|      "expected_kind": "pos_inf",
    #|      "function": "det_log",
    #|      "input_bits": "7FF0000000000000",
    #|      "source": "documented_project_contract"
    #|    },
    #|    {
    #|      "expected_kind": "preserve_positive_zero",
    #|      "function": "det_sqrt",
    #|      "input_bits": "0000000000000000",
    #|      "source": "documented_project_contract"
    #|    },
    #|    {
    #|      "expected_kind": "preserve_negative_zero",
    #|      "function": "det_sqrt",
    #|      "input_bits": "8000000000000000",
    #|      "source": "documented_project_contract"
    #|    },
    #|    {
    #|      "expected_kind": "nan",
    #|      "function": "det_sqrt",
    #|      "input_bits": "BFF0000000000000",
    #|      "source": "documented_project_contract"
    #|    },
    #|    {
    #|      "expected_kind": "pos_inf",
    #|      "function": "det_sqrt",
    #|      "input_bits": "7FF0000000000000",
    #|      "source": "documented_project_contract"
    #|    }
    #|  ],
    #|  "detmath_tolerances": {
    #|    "det_exp": {
    #|      "abs": 1e-15,
    #|      "basis": "det_exp ApproxError engineering bound (abs 1e-15, rel 1e-13) plus 10x headroom for Python math/NumPy/SciPy comparison",
    #|      "rel": 1e-12
    #|    },
    #|    "det_log": {
    #|      "abs": 1e-14,
    #|      "basis": "det_log ApproxError engineering bound (abs 1e-14, rel 1e-13) plus headroom for Python math/NumPy/SciPy comparison",
    #|      "rel": 1e-12
    #|    },
    #|    "det_sqrt": {
    #|      "abs": 1e-15,
    #|      "basis": "det_sqrt ApproxError engineering bound (abs 0, rel 1e-14) plus headroom for Python math/NumPy/SciPy comparison",
    #|      "rel": 1e-12
    #|    }
    #|  },
    #|  "diagnostics_cases": [
    #|    {
    #|      "canonical_bytes_hex": "4D434D43010400000028000000020000006327350100000000100000007000000061000000720000006900000074000000790000002D0000007200000065000000660000006500000072000000650000006E00000063000000650000000A000000700000007900000074000000680000006F0000006E0000002D0000007200000065000000660000009EEFA7C64B37E93F1283C0CAA145B63FCFF753E3A59BC43FA8C64B378941E03F6DE7FBA9F1D2E13F8FC2F5285C8FEE3F8716D9CEF753EF3F2FDD24068195DB3F85EB51B81E85DB3FC3F5285C8FC2ED3F21B0726891EDEC3F1D5A643BDF4FDD3F3F355EBA490CDA3FFA7E6ABC7493883F4260E5D022DBED3F0C022B8716D9E23F08AC1C5A643BDF3FF6285C8FC2F5C83F448B6CE7FBA9B13F91ED7C3F355EEA3FF0A7C64B3789E53F0C022B8716D9DE3F2FDD24068195D33F736891ED7C3FC53F62105839B4C8EE3F560E2DB29DEFEB3F4E62105839B4E43FB0726891ED7CE33FB6F3FDD478E9D63F5839B4C876BED73F52B81E85EB51B83F273108AC1C5AC43F5C8FC2F5285CEB3F0AD7A3703D0AEF3FCFF753E3A59BE43FEC51B81E85EBE93FC74B37894160DD3F6F1283C0CAA1E53F333333333333D33F931804560E2DE23FC74B37894160C53FB4C876BE9F1ADF3FB81E85EB51B8AE3F85EB51B81E85DB3F08AC1C5A643BEF3F9A9999999999D93F46B6F3FDD478ED3FF2D24D621058D93F25068195438BEC3F8D976E1283C0DA3FA69BC420B072EC3F6DE7FBA9F1D2DD3FC976BE9F1A2FED3F48E17A14AE47E13F8D976E1283C0EE3F7B14AE47E17AE43F2B8716D9CEF7A33F508D976E1283E83FEC51B81E85EBC13FC74B37894160ED3F4A0C022B8716D13FF2D24D621058B93FE17A14AE47E1DA3F3108AC1C5A64D33F5EBA490C022BE33F75931804560EE13FEE7C3F355EBAE93F736891ED7C3FE93FDBF97E6ABC74A33F8B6CE7FBA9F1B23FE17A14AE47E1D23FA69BC420B072D83FE5D022DBF97EE23FB6F3FDD478E9E63FFCA9F1D24D62EC3FD34D62105839B43FCDCCCCCCCCCCCC3FC3F5285C8FC2DD3F8D976E1283C0E23FAAF1D24D6210EC3FD7A3703D0AD7DB3FEA263108AC1CEA3FC520B0726891ED3FAAF1D24D6210D83F7D3F355EBA49DC3FE3A59BC420B0EE3FDBF97E6ABC74EF3F1383C0CAA145E23F1904560E2DB2E13F8D976E1283C0CA3FDF4F8D976E12C33FD7A3703D0AD7EB3FFA7E6ABC7493E83FEC51B81E85EBE13F3AB4C876BE9FDA3F448B6CE7FBA9D13F0BD7A3703D0AB73F3D0AD7A3703DF03FC976BE9F1A2FE93F75931804560EE93FD122DBF97E6AE03F115839B4C876E23FF6285C8FC2F5D03F9CC420B07268D93F6ABC74931804A63FB4C876BE9F1ACF3F355EBA490C02EB3F713D0AD7A370BD3FC520B0726891E53F295C8FC2F528F03FF6285C8FC2F5E03F17D9CEF753E3ED3F92ED7C3F355EDA3F7D3F355EBA49EC3F7B14AE47E17AD43F85EB51B81E85EB3FA8C64B378941D03F2FDD24068195EB3F3108AC1C5A64CB3F7B14AE47E17AEC3F999999999999C93F6991ED7C3F35EE3F894160E5D022CB3FD9CEF753E3A59B3F000000000000D03FA01A2FDD2406C13F7F6ABC749318D43FF6285C8FC2F5D03F4260E5D022DBD93FE04F8D976E12DB3FA4703D0AD7A3E03F068195438B6CE33FC976BE9F1A2FE53FBF9F1A2FDD24EA3F90C2F5285C8FEA3F78E9263108ACAC3FD9CEF753E3A59B3F273108AC1C5AD43F04560E2DB29DCF3F3108AC1C5A64E33F5A643BDF4F8DDF3F713D0AD7A370ED3F7B14AE47E17AE83FA245B6F3FDD4D03F4C37894160E5B03F54E3A59BC420E43FF6285C8FC2F5D83FFA7E6ABC7493983FAE47E17A14AEE73F7D3F355EBA49DC3F115839B4C876BE3F273108AC1C5AEC3F79E9263108ACE03F61E5D022DBF9D63F92ED7C3F355EEE3F5C8FC2F5285CEB3F96438B6CE7FBD93F52B81E85EB51D83F273108AC1C5AEC3F1904560E2DB2ED3FCBA145B6F3FDB43FF0A7C64B3789E13F15AE47E17A14E63F08AC1C5A643BCF3F20B0726891EDD43F38894160E5D0EE3F2FDD24068195EF3F8E976E1283C0E63F6F1283C0CAA1E53F0AD7A3703D0ADF3F9F1A2FDD2406D93F3D0AD7A3703DD23F4C37894160E5C03FD022DBF97E6ABC3F79E9263108ACEC3FB91E85EB51B8EE3F40355EBA490CE63F38894160E5D0EA3FA8C64B378941E03F5839B4C876BEE73F643BDF4F8D97D63F1B2FDD240681E53F79E9263108ACCC3F7F6ABC749318E43F60E5D022DBF9BE3F85EB51B81E85E33FBA490C022B87A63F2DB29DEFA7C6E33FAE47E17A14AEEF3F77BE9F1A2FDDE43FE27A14AE47E1EE3F63105839B4C8E63FB7F3FDD478E9EE3FF0A7C64B3789E93F2DB29DEFA7C6EF3F1F85EB51B81EED3F4A0C022B8716A93FEA263108AC1CAA3FFCA9F1D24D62C03F85EB51B81E85CB3F6DE7FBA9F1D2CD3FEB51B81E85EBD93FB29DEFA7C64BD73FAC1C5A643BDFE33F79E9263108ACE03F04560E2DB29DEB3FBB490C022B87E63FF4FDD478E926C13F9EEFA7C64B37ED3F3108AC1C5A64DB3F8716D9CEF753C33F560E2DB29DEFE73F91ED7C3F355EDA3FA245B6F3FDD4B83F92ED7C3F355EE63F6ABC74931804DE3FFED478E92631F03F5839B4C876BEEB3F0E2DB29DEFA7D63F37894160E5D0D23F365EBA490C02E73F022B8716D9CEE73F20B0726891EDBC3F25068195438BCC3FF6285C8FC2F5E03F343333333333E73F8A4160E5D022EF3FFCA9F1D24D62D03F7B14AE47E17ADC3FEC51B81E85EBE93F15AE47E17A14EE3FF3FDD478E926D93F1804560E2DB2DD3F2B8716D9CEF7EF3F931804560E2DF03F7D3F355EBA49E43F63105839B4C8E23FE17A14AE47E1D23FFED478E92631C83F8716D9CEF753EF3F08AC1C5A643BE73FEC51B81E85EBD13FC976BE9F1A2FDD3F78E9263108ACBC3F894160E5D022CB3F8C6CE7FBA9F1EE3F84C0CAA145B6EF3F08AC1C5A643BEB3FC420B0726891E93F263108AC1C5AE83FA8C64B378941E43FE8FBA9F1D24DE63F5A643BDF4F8DDF3F4A0C022B8716E53FA8C64B378941D83F4E62105839B4E43F3AB4C876BE9FD23FF4FDD478E926E53F1D5A643BDF4FCD3F3CDF4F8D976EE63F4E62105839B4C83F24068195438BE83F068195438B6CC73FB0726891ED7CEB3F46B6F3FDD478C93FDE2406819543EF3F0C022B8716D9CE3F5839B4C876BEBF3F2DB29DEFA7C6D33F38894160E5D0D23F986E1283C0CAD93F5C8FC2F5285CDF3F23DBF97E6ABCE03F62105839B4C8E63F9CC420B07268E53FB81E85EB51B8EE3FB6F3FDD478E9EA3FBC7493180456CE3F39B4C876BE9FF03FC876BE9F1A2FE13FA01A2FDD2406D13F04560E2DB29DEB3F508D976E1283E03F8195438B6CE7CB3FF2D24D621058E93FE04F8D976E12E33FA245B6F3FDD4B83F000000000000F03F333333333333DB3F83C0CAA145B6DB3F20B0726891EDE83FA69BC420B072EC3F22DBF97E6ABCC43F560E2DB29DEFD73F941804560E2DE23FD24D62105839EC3F000000000000F03F37894160E5D0DA3F1B2FDD240681DD3F8816D9CEF753EF3F3E0AD7A3703DEE3F941804560E2DE23F1D5A643BDF4FDD3F068195438B6CC73F022B8716D9CEEF3F1283C0CAA145EA3F16D9CEF753E3E13F08AC1C5A643BDF3F333333333333C33F5EBA490C022BC73FA69BC420B072E83F4E62105839B4EC3F3F355EBA490CDA3F24068195438BE43FDBF97E6ABC74B33F3BDF4F8D976EDA3FFA7E6ABC7493E83FE17A14AE47E1CA3FB29DEFA7C64BDF3F7B14AE47E17AF03F",
    #|      "chain_hash": "D6D14015DA296BD7",
    #|      "data_bits": [
    #|        "3FE9374BC6A7EF9E",
    #|        "3FB645A1CAC08312",
    #|        "3FC49BA5E353F7CF",
    #|        "3FE04189374BC6A8",
    #|        "3FE1D2F1A9FBE76D",
    #|        "3FEE8F5C28F5C28F",
    #|        "3FEF53F7CED91687",
    #|        "3FDB95810624DD2F",
    #|        "3FDB851EB851EB85",
    #|        "3FEDC28F5C28F5C3",
    #|        "3FECED916872B021",
    #|        "3FDD4FDF3B645A1D",
    #|        "3FDA0C49BA5E353F",
    #|        "3F889374BC6A7EFA",
    #|        "3FEDDB22D0E56042",
    #|        "3FE2D916872B020C",
    #|        "3FDF3B645A1CAC08",
    #|        "3FC8F5C28F5C28F6",
    #|        "3FB1A9FBE76C8B44",
    #|        "3FEA5E353F7CED91",
    #|        "3FE589374BC6A7F0",
    #|        "3FDED916872B020C",
    #|        "3FD395810624DD2F",
    #|        "3FC53F7CED916873",
    #|        "3FEEC8B439581062",
    #|        "3FEBEF9DB22D0E56",
    #|        "3FE4B4395810624E",
    #|        "3FE37CED916872B0",
    #|        "3FD6E978D4FDF3B6",
    #|        "3FD7BE76C8B43958",
    #|        "3FB851EB851EB852",
    #|        "3FC45A1CAC083127",
    #|        "3FEB5C28F5C28F5C",
    #|        "3FEF0A3D70A3D70A",
    #|        "3FE49BA5E353F7CF",
    #|        "3FE9EB851EB851EC",
    #|        "3FDD604189374BC7",
    #|        "3FE5A1CAC083126F",
    #|        "3FD3333333333333",
    #|        "3FE22D0E56041893",
    #|        "3FC5604189374BC7",
    #|        "3FDF1A9FBE76C8B4",
    #|        "3FAEB851EB851EB8",
    #|        "3FDB851EB851EB85",
    #|        "3FEF3B645A1CAC08",
    #|        "3FD999999999999A",
    #|        "3FED78D4FDF3B646",
    #|        "3FD95810624DD2F2",
    #|        "3FEC8B4395810625",
    #|        "3FDAC083126E978D",
    #|        "3FEC72B020C49BA6",
    #|        "3FDDD2F1A9FBE76D",
    #|        "3FED2F1A9FBE76C9",
    #|        "3FE147AE147AE148",
    #|        "3FEEC083126E978D",
    #|        "3FE47AE147AE147B",
    #|        "3FA3F7CED916872B",
    #|        "3FE883126E978D50",
    #|        "3FC1EB851EB851EC",
    #|        "3FED604189374BC7",
    #|        "3FD116872B020C4A",
    #|        "3FB95810624DD2F2",
    #|        "3FDAE147AE147AE1",
    #|        "3FD3645A1CAC0831",
    #|        "3FE32B020C49BA5E",
    #|        "3FE10E5604189375",
    #|        "3FE9BA5E353F7CEE",
    #|        "3FE93F7CED916873",
    #|        "3FA374BC6A7EF9DB",
    #|        "3FB2F1A9FBE76C8B",
    #|        "3FD2E147AE147AE1",
    #|        "3FD872B020C49BA6",
    #|        "3FE27EF9DB22D0E5",
    #|        "3FE6E978D4FDF3B6",
    #|        "3FEC624DD2F1A9FC",
    #|        "3FB4395810624DD3",
    #|        "3FCCCCCCCCCCCCCD",
    #|        "3FDDC28F5C28F5C3",
    #|        "3FE2C083126E978D",
    #|        "3FEC10624DD2F1AA",
    #|        "3FDBD70A3D70A3D7",
    #|        "3FEA1CAC083126EA",
    #|        "3FED916872B020C5",
    #|        "3FD810624DD2F1AA",
    #|        "3FDC49BA5E353F7D",
    #|        "3FEEB020C49BA5E3",
    #|        "3FEF74BC6A7EF9DB",
    #|        "3FE245A1CAC08313",
    #|        "3FE1B22D0E560419",
    #|        "3FCAC083126E978D",
    #|        "3FC3126E978D4FDF",
    #|        "3FEBD70A3D70A3D7",
    #|        "3FE89374BC6A7EFA",
    #|        "3FE1EB851EB851EC",
    #|        "3FDA9FBE76C8B43A",
    #|        "3FD1A9FBE76C8B44",
    #|        "3FB70A3D70A3D70B",
    #|        "3FF03D70A3D70A3D",
    #|        "3FE92F1A9FBE76C9",
    #|        "3FE90E5604189375",
    #|        "3FE06A7EF9DB22D1",
    #|        "3FE276C8B4395811",
    #|        "3FD0F5C28F5C28F6",
    #|        "3FD96872B020C49C",
    #|        "3FA604189374BC6A",
    #|        "3FCF1A9FBE76C8B4",
    #|        "3FEB020C49BA5E35",
    #|        "3FBD70A3D70A3D71",
    #|        "3FE5916872B020C5",
    #|        "3FF028F5C28F5C29",
    #|        "3FE0F5C28F5C28F6",
    #|        "3FEDE353F7CED917",
    #|        "3FDA5E353F7CED92",
    #|        "3FEC49BA5E353F7D",
    #|        "3FD47AE147AE147B",
    #|        "3FEB851EB851EB85",
    #|        "3FD04189374BC6A8",
    #|        "3FEB95810624DD2F",
    #|        "3FCB645A1CAC0831",
    #|        "3FEC7AE147AE147B",
    #|        "3FC9999999999999",
    #|        "3FEE353F7CED9169",
    #|        "3FCB22D0E5604189",
    #|        "3F9BA5E353F7CED9",
    #|        "3FD0000000000000",
    #|        "3FC10624DD2F1AA0",
    #|        "3FD4189374BC6A7F",
    #|        "3FD0F5C28F5C28F6",
    #|        "3FD9DB22D0E56042",
    #|        "3FDB126E978D4FE0",
    #|        "3FE0A3D70A3D70A4",
    #|        "3FE36C8B43958106",
    #|        "3FE52F1A9FBE76C9",
    #|        "3FEA24DD2F1A9FBF",
    #|        "3FEA8F5C28F5C290",
    #|        "3FACAC083126E978",
    #|        "3F9BA5E353F7CED9",
    #|        "3FD45A1CAC083127",
    #|        "3FCF9DB22D0E5604",
    #|        "3FE3645A1CAC0831",
    #|        "3FDF8D4FDF3B645A",
    #|        "3FED70A3D70A3D71",
    #|        "3FE87AE147AE147B",
    #|        "3FD0D4FDF3B645A2",
    #|        "3FB0E5604189374C",
    #|        "3FE420C49BA5E354",
    #|        "3FD8F5C28F5C28F6",
    #|        "3F989374BC6A7EFA",
    #|        "3FE7AE147AE147AE",
    #|        "3FDC49BA5E353F7D",
    #|        "3FBE76C8B4395811",
    #|        "3FEC5A1CAC083127",
    #|        "3FE0AC083126E979",
    #|        "3FD6F9DB22D0E561",
    #|        "3FEE5E353F7CED92",
    #|        "3FEB5C28F5C28F5C",
    #|        "3FD9FBE76C8B4396",
    #|        "3FD851EB851EB852",
    #|        "3FEC5A1CAC083127",
    #|        "3FEDB22D0E560419",
    #|        "3FB4FDF3B645A1CB",
    #|        "3FE189374BC6A7F0",
    #|        "3FE6147AE147AE15",
    #|        "3FCF3B645A1CAC08",
    #|        "3FD4ED916872B020",
    #|        "3FEED0E560418938",
    #|        "3FEF95810624DD2F",
    #|        "3FE6C083126E978E",
    #|        "3FE5A1CAC083126F",
    #|        "3FDF0A3D70A3D70A",
    #|        "3FD90624DD2F1A9F",
    #|        "3FD23D70A3D70A3D",
    #|        "3FC0E5604189374C",
    #|        "3FBC6A7EF9DB22D0",
    #|        "3FECAC083126E979",
    #|        "3FEEB851EB851EB9",
    #|        "3FE60C49BA5E3540",
    #|        "3FEAD0E560418938",
    #|        "3FE04189374BC6A8",
    #|        "3FE7BE76C8B43958",
    #|        "3FD6978D4FDF3B64",
    #|        "3FE5810624DD2F1B",
    #|        "3FCCAC083126E979",
    #|        "3FE4189374BC6A7F",
    #|        "3FBEF9DB22D0E560",
    #|        "3FE3851EB851EB85",
    #|        "3FA6872B020C49BA",
    #|        "3FE3C6A7EF9DB22D",
    #|        "3FEFAE147AE147AE",
    #|        "3FE4DD2F1A9FBE77",
    #|        "3FEEE147AE147AE2",
    #|        "3FE6C8B439581063",
    #|        "3FEEE978D4FDF3B7",
    #|        "3FE989374BC6A7F0",
    #|        "3FEFC6A7EF9DB22D",
    #|        "3FED1EB851EB851F",
    #|        "3FA916872B020C4A",
    #|        "3FAA1CAC083126EA",
    #|        "3FC0624DD2F1A9FC",
    #|        "3FCB851EB851EB85",
    #|        "3FCDD2F1A9FBE76D",
    #|        "3FD9EB851EB851EB",
    #|        "3FD74BC6A7EF9DB2",
    #|        "3FE3DF3B645A1CAC",
    #|        "3FE0AC083126E979",
    #|        "3FEB9DB22D0E5604",
    #|        "3FE6872B020C49BB",
    #|        "3FC126E978D4FDF4",
    #|        "3FED374BC6A7EF9E",
    #|        "3FDB645A1CAC0831",
    #|        "3FC353F7CED91687",
    #|        "3FE7EF9DB22D0E56",
    #|        "3FDA5E353F7CED91",
    #|        "3FB8D4FDF3B645A2",
    #|        "3FE65E353F7CED92",
    #|        "3FDE04189374BC6A",
    #|        "3FF03126E978D4FE",
    #|        "3FEBBE76C8B43958",
    #|        "3FD6A7EF9DB22D0E",
    #|        "3FD2D0E560418937",
    #|        "3FE7020C49BA5E36",
    #|        "3FE7CED916872B02",
    #|        "3FBCED916872B020",
    #|        "3FCC8B4395810625",
    #|        "3FE0F5C28F5C28F6",
    #|        "3FE7333333333334",
    #|        "3FEF22D0E560418A",
    #|        "3FD0624DD2F1A9FC",
    #|        "3FDC7AE147AE147B",
    #|        "3FE9EB851EB851EC",
    #|        "3FEE147AE147AE15",
    #|        "3FD926E978D4FDF3",
    #|        "3FDDB22D0E560418",
    #|        "3FEFF7CED916872B",
    #|        "3FF02D0E56041893",
    #|        "3FE449BA5E353F7D",
    #|        "3FE2C8B439581063",
    #|        "3FD2E147AE147AE1",
    #|        "3FC83126E978D4FE",
    #|        "3FEF53F7CED91687",
    #|        "3FE73B645A1CAC08",
    #|        "3FD1EB851EB851EC",
    #|        "3FDD2F1A9FBE76C9",
    #|        "3FBCAC083126E978",
    #|        "3FCB22D0E5604189",
    #|        "3FEEF1A9FBE76C8C",
    #|        "3FEFB645A1CAC084",
    #|        "3FEB3B645A1CAC08",
    #|        "3FE9916872B020C4",
    #|        "3FE85A1CAC083126",
    #|        "3FE44189374BC6A8",
    #|        "3FE64DD2F1A9FBE8",
    #|        "3FDF8D4FDF3B645A",
    #|        "3FE516872B020C4A",
    #|        "3FD84189374BC6A8",
    #|        "3FE4B4395810624E",
    #|        "3FD29FBE76C8B43A",
    #|        "3FE526E978D4FDF4",
    #|        "3FCD4FDF3B645A1D",
    #|        "3FE66E978D4FDF3C",
    #|        "3FC8B4395810624E",
    #|        "3FE88B4395810624",
    #|        "3FC76C8B43958106",
    #|        "3FEB7CED916872B0",
    #|        "3FC978D4FDF3B646",
    #|        "3FEF4395810624DE",
    #|        "3FCED916872B020C",
    #|        "3FBFBE76C8B43958",
    #|        "3FD3C6A7EF9DB22D",
    #|        "3FD2D0E560418938",
    #|        "3FD9CAC083126E98",
    #|        "3FDF5C28F5C28F5C",
    #|        "3FE0BC6A7EF9DB23",
    #|        "3FE6C8B439581062",
    #|        "3FE56872B020C49C",
    #|        "3FEEB851EB851EB8",
    #|        "3FEAE978D4FDF3B6",
    #|        "3FCE5604189374BC",
    #|        "3FF09FBE76C8B439",
    #|        "3FE12F1A9FBE76C8",
    #|        "3FD10624DD2F1AA0",
    #|        "3FEB9DB22D0E5604",
    #|        "3FE083126E978D50",
    #|        "3FCBE76C8B439581",
    #|        "3FE95810624DD2F2",
    #|        "3FE3126E978D4FE0",
    #|        "3FB8D4FDF3B645A2",
    #|        "3FF0000000000000",
    #|        "3FDB333333333333",
    #|        "3FDBB645A1CAC083",
    #|        "3FE8ED916872B020",
    #|        "3FEC72B020C49BA6",
    #|        "3FC4BC6A7EF9DB22",
    #|        "3FD7EF9DB22D0E56",
    #|        "3FE22D0E56041894",
    #|        "3FEC395810624DD2",
    #|        "3FF0000000000000",
    #|        "3FDAD0E560418937",
    #|        "3FDD810624DD2F1B",
    #|        "3FEF53F7CED91688",
    #|        "3FEE3D70A3D70A3E",
    #|        "3FE22D0E56041894",
    #|        "3FDD4FDF3B645A1D",
    #|        "3FC76C8B43958106",
    #|        "3FEFCED916872B02",
    #|        "3FEA45A1CAC08312",
    #|        "3FE1E353F7CED916",
    #|        "3FDF3B645A1CAC08",
    #|        "3FC3333333333333",
    #|        "3FC72B020C49BA5E",
    #|        "3FE872B020C49BA6",
    #|        "3FECB4395810624E",
    #|        "3FDA0C49BA5E353F",
    #|        "3FE48B4395810624",
    #|        "3FB374BC6A7EF9DB",
    #|        "3FDA6E978D4FDF3B",
    #|        "3FE89374BC6A7EFA",
    #|        "3FCAE147AE147AE1",
    #|        "3FDF4BC6A7EF9DB2",
    #|        "3FF07AE147AE147B"
    #|      ],
    #|      "kernel_name": "python-ref",
    #|      "model_name": "parity-reference",
    #|      "n_chains": 4,
    #|      "n_params": 2,
    #|      "n_steps": 40,
    #|      "name": "main_reference_chains",
    #|      "reference_arviz": {
    #|        "ess_bulk": [
    #|          {
    #|            "bits": "40640B426CF1AB27",
    #|            "kind": "finite"
    #|          },
    #|          {
    #|            "bits": "406BAD0617E3671C",
    #|            "kind": "finite"
    #|          }
    #|        ],
    #|        "mcse_mean": [
    #|          {
    #|            "bits": "3F987EACA74CDD2D",
    #|            "kind": "finite"
    #|          },
    #|          {
    #|            "bits": "3F94018CDD54B425",
    #|            "kind": "finite"
    #|          }
    #|        ],
    #|        "methods": {
    #|          "ess": "bulk",
    #|          "mcse": "mean",
    #|          "r_hat": "split"
    #|        },
    #|        "r_hat": [
    #|          {
    #|            "bits": "3FEF7483B419E8AC",
    #|            "kind": "finite"
    #|          },
    #|          {
    #|            "bits": "3FEFE885BED84E12",
    #|            "kind": "finite"
    #|          }
    #|        ]
    #|      },
    #|      "reference_numpy": {
    #|        "n_chains": 4,
    #|        "n_params": 2,
    #|        "n_steps": 40,
    #|        "overall_status": "low_ess",
    #|        "params": [
    #|          {
    #|            "ess": {
    #|              "bits": "406220F7F061EA69",
    #|              "kind": "finite"
    #|            },
    #|            "mcse": {
    #|              "bits": "3F998FC4D2634183",
    #|              "kind": "finite"
    #|            },
    #|            "r_hat": {
    #|              "bits": "3FEF7483B419E8AD",
    #|              "kind": "finite"
    #|            },
    #|            "status": "low_ess"
    #|          },
    #|          {
    #|            "ess": {
    #|              "bits": "4064000000000000",
    #|              "kind": "finite"
    #|            },
    #|            "mcse": {
    #|              "bits": "3F973919F7AD46F1",
    #|              "kind": "finite"
    #|            },
    #|            "r_hat": {
    #|              "bits": "3FEFE885BED84E13",
    #|              "kind": "finite"
    #|            },
    #|            "status": "low_ess"
    #|          }
    #|        ]
    #|      },
    #|      "reference_stdlib": {
    #|        "n_chains": 4,
    #|        "n_params": 2,
    #|        "n_steps": 40,
    #|        "overall_status": "low_ess",
    #|        "params": [
    #|          {
    #|            "ess": {
    #|              "bits": "406220F7F061EA69",
    #|              "kind": "finite"
    #|            },
    #|            "mcse": {
    #|              "bits": "3F998FC4D2634183",
    #|              "kind": "finite"
    #|            },
    #|            "r_hat": {
    #|              "bits": "3FEF7483B419E8AD",
    #|              "kind": "finite"
    #|            },
    #|            "status": "low_ess"
    #|          },
    #|          {
    #|            "ess": {
    #|              "bits": "4064000000000000",
    #|              "kind": "finite"
    #|            },
    #|            "mcse": {
    #|              "bits": "3F973919F7AD46F1",
    #|              "kind": "finite"
    #|            },
    #|            "r_hat": {
    #|              "bits": "3FEFE885BED84E13",
    #|              "kind": "finite"
    #|            },
    #|            "status": "low_ess"
    #|          }
    #|        ]
    #|      },
    #|      "seed": "0000000001352763"
    #|    },
    #|    {
    #|      "canonical_bytes_hex": "4D434D430102000000060000000100000065000000000000000F0000007000000061000000720000006900000074000000790000002D000000630000006F0000006E0000007300000074000000610000006E000000740000000A000000700000007900000074000000680000006F0000006E0000002D000000720000006500000066000000000000000000084000000000000008400000000000000840000000000000084000000000000008400000000000000840000000000000084000000000000008400000000000000840000000000000084000000000000008400000000000000840",
    #|      "chain_hash": "5E83555C221B88E5",
    #|      "data_bits": [
    #|        "4008000000000000",
    #|        "4008000000000000",
    #|        "4008000000000000",
    #|        "4008000000000000",
    #|        "4008000000000000",
    #|        "4008000000000000",
    #|        "4008000000000000",
    #|        "4008000000000000",
    #|        "4008000000000000",
    #|        "4008000000000000",
    #|        "4008000000000000",
    #|        "4008000000000000"
    #|      ],
    #|      "kernel_name": "python-ref",
    #|      "model_name": "parity-constant",
    #|      "n_chains": 2,
    #|      "n_params": 1,
    #|      "n_steps": 6,
    #|      "name": "constant_degenerate",
    #|      "reference_numpy": null,
    #|      "reference_stdlib": {
    #|        "n_chains": 2,
    #|        "n_params": 1,
    #|        "n_steps": 6,
    #|        "overall_status": "degenerate_variance",
    #|        "params": [
    #|          {
    #|            "ess": {
    #|              "bits": "7FF8000000000000",
    #|              "kind": "nan"
    #|            },
    #|            "mcse": {
    #|              "bits": "7FF8000000000000",
    #|              "kind": "nan"
    #|            },
    #|            "r_hat": {
    #|              "bits": "7FF8000000000000",
    #|              "kind": "nan"
    #|            },
    #|            "status": "degenerate_variance"
    #|          }
    #|        ]
    #|      },
    #|      "seed": "0000000000000065"
    #|    },
    #|    {
    #|      "canonical_bytes_hex": "4D434D430101000000060000000100000066000000000000000C0000007000000061000000720000006900000074000000790000002D00000073000000680000006F00000072000000740000000A000000700000007900000074000000680000006F0000006E0000002D000000720000006500000066000000000000000000E03F000000000000E03F000000000000E03F000000000000E03F000000000000E03F000000000000E03F",
    #|      "chain_hash": "F7D09DD02B48ABBA",
    #|      "data_bits": [
    #|        "3FE0000000000000",
    #|        "3FE0000000000000",
    #|        "3FE0000000000000",
    #|        "3FE0000000000000",
    #|        "3FE0000000000000",
    #|        "3FE0000000000000"
    #|      ],
    #|      "kernel_name": "python-ref",
    #|      "model_name": "parity-short",
    #|      "n_chains": 1,
    #|      "n_params": 1,
    #|      "n_steps": 6,
    #|      "name": "insufficient_samples",
    #|      "reference_numpy": null,
    #|      "reference_stdlib": {
    #|        "n_chains": 1,
    #|        "n_params": 1,
    #|        "n_steps": 6,
    #|        "overall_status": "insufficient_samples",
    #|        "params": [
    #|          {
    #|            "ess": {
    #|              "bits": "7FF8000000000000",
    #|              "kind": "nan"
    #|            },
    #|            "mcse": {
    #|              "bits": "7FF8000000000000",
    #|              "kind": "nan"
    #|            },
    #|            "r_hat": {
    #|              "bits": "7FF8000000000000",
    #|              "kind": "nan"
    #|            },
    #|            "status": "insufficient_samples"
    #|          }
    #|        ]
    #|      },
    #|      "seed": "0000000000000066"
    #|    },
    #|    {
    #|      "canonical_bytes_hex": "4D434D430102000000060000000100000067000000000000000A0000007000000061000000720000006900000074000000790000002D0000006E000000610000006E0000000A000000700000007900000074000000680000006F0000006E0000002D000000720000006500000066000000000000000000D03F000000000000F87F000000000000D03F000000000000D03F000000000000D03F000000000000D03F000000000000D03F000000000000D03F000000000000D03F000000000000D03F000000000000D03F000000000000D03F",
    #|      "chain_hash": "792917533897D025",
    #|      "data_bits": [
    #|        "3FD0000000000000",
    #|        "7FF8000000000000",
    #|        "3FD0000000000000",
    #|        "3FD0000000000000",
    #|        "3FD0000000000000",
    #|        "3FD0000000000000",
    #|        "3FD0000000000000",
    #|        "3FD0000000000000",
    #|        "3FD0000000000000",
    #|        "3FD0000000000000",
    #|        "3FD0000000000000",
    #|        "3FD0000000000000"
    #|      ],
    #|      "kernel_name": "python-ref",
    #|      "model_name": "parity-nan",
    #|      "n_chains": 2,
    #|      "n_params": 1,
    #|      "n_steps": 6,
    #|      "name": "non_finite_input",
    #|      "reference_numpy": null,
    #|      "reference_stdlib": {
    #|        "n_chains": 2,
    #|        "n_params": 1,
    #|        "n_steps": 6,
    #|        "overall_status": "non_finite",
    #|        "params": [
    #|          {
    #|            "ess": {
    #|              "bits": "7FF8000000000000",
    #|              "kind": "nan"
    #|            },
    #|            "mcse": {
    #|              "bits": "7FF8000000000000",
    #|              "kind": "nan"
    #|            },
    #|            "r_hat": {
    #|              "bits": "7FF8000000000000",
    #|              "kind": "nan"
    #|            },
    #|            "status": "non_finite"
    #|          }
    #|        ]
    #|      },
    #|      "seed": "0000000000000067"
    #|    },
    #|    {
    #|      "canonical_bytes_hex": "4D434D430102000000040000000100000068000000000000000B0000007000000061000000720000006900000074000000790000002D0000007A00000065000000720000006F0000000A000000700000007900000074000000680000006F0000006E0000002D00000072000000650000006600000000000000000000800000000000000000000000000000008000000000000000000000000000000080000000000000000000000000000000800000000000000000",
    #|      "chain_hash": "492B388EABA06952",
    #|      "data_bits": [
    #|        "8000000000000000",
    #|        "0000000000000000",
    #|        "8000000000000000",
    #|        "0000000000000000",
    #|        "8000000000000000",
    #|        "0000000000000000",
    #|        "8000000000000000",
    #|        "0000000000000000"
    #|      ],
    #|      "kernel_name": "python-ref",
    #|      "model_name": "parity-zero",
    #|      "n_chains": 2,
    #|      "n_params": 1,
    #|      "n_steps": 4,
    #|      "name": "signed_zero_degenerate",
    #|      "reference_numpy": null,
    #|      "reference_stdlib": {
    #|        "n_chains": 2,
    #|        "n_params": 1,
    #|        "n_steps": 4,
    #|        "overall_status": "degenerate_variance",
    #|        "params": [
    #|          {
    #|            "ess": {
    #|              "bits": "7FF8000000000000",
    #|              "kind": "nan"
    #|            },
    #|            "mcse": {
    #|              "bits": "7FF8000000000000",
    #|              "kind": "nan"
    #|            },
    #|            "r_hat": {
    #|              "bits": "7FF8000000000000",
    #|              "kind": "nan"
    #|            },
    #|            "status": "degenerate_variance"
    #|          }
    #|        ]
    #|      },
    #|      "seed": "0000000000000068"
    #|    }
    #|  ],
    #|  "diagnostics_tolerances": {
    #|    "abs": 1e-12,
    #|    "basis": "det_sqrt engineering bound ~1e-14 plus different summation order and independent NumPy/Python reference implementations; ArviZ split R-hat (method='split') is compared within this tolerance, while ArviZ bulk ESS/mean MCSE are informational due estimator differences; relative 1e-9 is a conservative cross-implementation tolerance, not a formal error bound.",
    #|    "rel": 1e-09
    #|  },
    #|  "environment": {
    #|    "arviz_version": "1.4.0",
    #|    "command": "python tools/gen_reference.py --output tools/reference_fixture.json",
    #|    "detmath_backends": [
    #|      "math",
    #|      "numpy",
    #|      "scipy"
    #|    ],
    #|    "diagnostics_backends": [
    #|      "stdlib",
    #|      "numpy",
    #|      "arviz"
    #|    ],
    #|    "notes": [
    #|      "All exact integer, hash, and bit-pattern values are stored as hexadecimal strings.",
    #|      "Floating reference metrics are stored as IEEE-754 bit patterns plus kind (finite/nan/pos_inf/neg_inf).",
    #|      "Python math raises ValueError for det_log(0), det_log(-1) and det_sqrt(-1); special cases are compared to the documented project contract instead of Python exceptions.",
    #|      "Tolerances are explicit in the fixture; tolerance comparison uses abs(actual-reference) <= abs_tol + rel_tol * abs(reference).",
    #|      "NumPy 2.5.4 detected and used for an additional vectorized diagnostic reference.",
    #|      "SciPy 1.18.1 detected and used for detmath references: scipy.special.expm1 for exp, scipy.special.xlogy(1, x) for log, and scipy.linalg.sqrtm for sqrt.",
    #|      "ArviZ 1.4.0 detected and used for split R-hat on main_reference_chains via arviz.rhat(..., method='split'); ArviZ bulk ESS and mean MCSE use different estimator definitions and are recorded as informational references (not tight-tolerance assertions)."
    #|    ],
    #|    "numpy_version": "2.5.4",
    #|    "platform": "Windows-11-10.0.26200-SP0",
    #|    "python_implementation": "CPython",
    #|    "python_version": "3.12.0",
    #|    "reference_backends": [
    #|      "stdlib",
    #|      "numpy",
    #|      "scipy",
    #|      "arviz"
    #|    ],
    #|    "scipy_version": "1.18.1"
    #|  },
    #|  "format_version": 1,
    #|  "generator": "tools/gen_reference.py",
    #|  "rng": {
    #|    "next_below_17_seed42": [
    #|      1,
    #|      14,
    #|      11,
    #|      15,
    #|      7,
    #|      4,
    #|      4,
    #|      6
    #|    ],
    #|    "splitmix64": [
    #|      {
    #|        "input": "0000000000000000",
    #|        "output": "E220A8397B1DCDAF"
    #|      },
    #|      {
    #|        "input": "0000000000000001",
    #|        "output": "910A2DEC89025CC1"
    #|      },
    #|      {
    #|        "input": "9E3779B97F4A7C15",
    #|        "output": "6E789E6AA1B965F4"
    #|      },
    #|      {
    #|        "input": "DEADBEEFCAFEBABE",
    #|        "output": "0D7D93560D1929D2"
    #|      }
    #|    ],
    #|    "uniform_open01_seed42_bits": [
    #|      "3FB5780B2E0C2EC0",
    #|      "3FD84136619B444E",
    #|      "3FE5C2EA66473C93",
    #|      "3FED9715A8E0766C"
    #|    ],
    #|    "xoshiro256starstar_seed0": {
    #|      "output_hash_16": "E2DA1791C8B55E28",
    #|      "outputs": [
    #|        "99EC5F36CB75F2B4",
    #|        "BF6E1F784956452A",
    #|        "1A5F849D4933E6E0",
    #|        "6AA594F1262D2D2C",
    #|        "BBA5AD4A1F842E59",
    #|        "FFEF8375D9EBCACA",
    #|        "6C160DEED2F54C98",
    #|        "8920AD648FC30A3F"
    #|      ],
    #|      "seed": "0000000000000000",
    #|      "state_hash_after_outputs": "99E1B71782C2AB44"
    #|    }
    #|  }
    #|}
  text
}
