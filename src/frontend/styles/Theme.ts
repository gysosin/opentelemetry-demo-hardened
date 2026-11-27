// Copyright The OpenTelemetry Authors
// SPDX-License-Identifier: Apache-2.0

import { DefaultTheme } from 'styled-components';

const Theme: DefaultTheme = {
  colors: {
    otelBlue: '#004a93',
    otelYellow: '#ea143d',
    otelGray: '#123d66',
    otelRed: '#ea143d',
    backgroundGray: '#f4f4f4',
    lightBorderGray: 'rgba(0, 74, 147, 0.3)',
    borderGray: '#123d66',
    textGray: '#1a1a1a',
    textLightGray: '#6b6b6b',
    white: '#FFFFFF',
  },
  breakpoints: {
    desktop: '@media (min-width: 768px)',
  },
  sizes: {
    mxLarge: '22px',
    mLarge: '20px',
    mMedium: '14px',
    mSmall: '12px',
    dxLarge: '58px',
    dLarge: '40px',
    dMedium: '18px',
    dSmall: '16px',
    nano: '8px',
  },
  fonts: {
    bold: '800',
    regular: '500',
    semiBold: '700',
    light: '400',
  },
};

export default Theme;
