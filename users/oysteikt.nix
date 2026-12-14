{ pkgs, ... }:
{
  users.users.oysteikt = {
    isNormalUser = true;
    description = "basement dweller";
    extraGroups = [
      "wheel"
      "drift"
      "nix-builder-users"
    ];

    packages = with pkgs; [
      bottom
      eza
    ];

    openssh.authorizedKeys.keys = [
      "ssh-mldsa44-ed25519 AAAAE3NzaC1tbGRzYTQ0LWVkMjU1MTkAAAVAmz+bHa673EUGKy7iwHrk7ElXQzmHT12qLF+8qmwb8WqqEqEAcS7yUupfuCoafVcmLbNSDDSYoNUemCA2OyeSSqo+0OOTI6QQ/PCadu+nPaByW1HC1Pb+t0xr8LIhMej60aVuad9cwphN/ytlQCRqhRP2VABgZiLoIgiSRaIfAaCkS73QTkpUcOemYLvf6cMyJlLSrLNHrWPeuS+SKqIGpExaKcc2jIIffTBysHDdDN0Ha5hZbZxkUQtaCu1p5B5BEYpYjj5pT9zyv7ueYGzSIqZzleRpAqfj6a5bb9oF05Wt9jixc5nS2w03e5WhUjnuVOTz5xj1psLig3WSBP5OdoqPGt10qgNmwuv1roZ4kXGNy46yHKldCW7BZ8ovvtJGzH5AT7DgnbsfIt7ylrVq9DnSz44fnrCFza3K8TeegSqRyrHOyomcvqzYBDkG8Xu/LhC3chUZNbqw32HLxPPGADknsp2shASWIl5RFxH71cV/rYjq4eIM3ZGGpxidR4Fk+HK/voWfK/nTnN/t55GSvVDtGOWm8mkbxL/niFlj/y9rRfWyy5zu53DEIGUrXy7Z301E4la5DtAUZrAPNaubHmF1Q1Uq0BvJcEZq8D2SOhJ7vOF0gMzjlu8heqTEJ5ScRlr131IEw17X5bLc95qdfMyCV9kv5tyzYnLKzSUV3eYi2A+fPy9epkp0NNEQIBDCRgQU3ssMmswISxOcGEbZTkHVat1mydbkoWERgw3j8GELfb1qHm5g6dGeQ/fWNmj6koc36ku9ihxym0aFkbr432FaBzNcFq43lym9b4PLV2a7FPmBMpXcnU+H3rU7CnmVGdApNerPhW14qAulObPqt3bUG7YzQnIVYZXXsUf6OzKdkkc/0qpQEVHOAv1tpG24caVPPQ7R3AsITXfbfmLdo/TkRYV339i6d7i9WZve9yihtnMW0Bffr4P6JCL7FDMdWhXZI//UPhvA6vlJnPXq9QvgX13lrqCRLvWns7C+u03GN3qzbtIY7eln5YrMVToAWaCaOhl4AC76v5R+XoCxyzv6Da6JAk+vrL/7AM0tV1sAuwOlr+OjkRFCsWTg/63KNKp4YODof3lYcxjeNvENQ4Alx16Cf1V1LtnvSSFe+XHYCL2iUpSlHAsonK/+UbsMakyc3ClFGyTRHx2Mmgmmj0Slhuwr9qy8y+3wi+GNVqNSPMtnt1tbtP47wbQPvDsRY/G8qN5hgeiNUJDtdLVsTMWHRUXiBMOLiq0+sT3R9Q2OibmiCGE2/512gKo6RStursFA++AcvQ3eaTCbfIAdaDrvz4y8IPcZURI1L7htIieEXsJGHJTHa3ovrxAJNWLNDVJoe/z4X0KTCxEbp5vYhJpn0y28R7GQ+X8QiQhublv2+8qDMYCHsyCp9iqIQr15iguG0D+aWd2nxtpumGR4Orilszx04V9h5SXN2VjOP0uD4EQBPXdFZgP40ugSd3V++B67ZngHi+mRLgmFBx+3yBIpST4RqOCBIvAfOVkZCYnIhBjwC3WvOygPwIOgmKtH3ZahgmUe76jFykg3fDDSCZcOeJA8oZ+7uSRip7hvaNyRGNK21T0xVTHGFWhk9d/PNEFhorJ3qaplBfIIZVu3gJI3fs9BDncRd/gqhL6sQAjDcFgnsFm0eAI4lzawyLCNQHiccEOr4Tw8Vt+BgG458ArOrp7kt1eWltdgPQ5TUJQbo7PtgyGR884t3/zmU+jKzzGVLBERb1bXxRsK2ibExokJiFGAZlQI2H51/Rr5bUvUtS4Yfv/+afM+3ySEqxUa oysteikt@pvv"
    ];
  };
}
