import 'dart:convert';
import 'dart:io';

void main() {
  // A generic valid small white icon (a star or circle)
  const String base64Png = "iVBORw0KGgoAAAANSUhEUgAAADAAAAAwCAYAAABXAvmHAAAAAXNSR0IArs4c6QAAAARnQU1BAACxjwv8YQUAAAAJcEhZcwAADsMAAA7DAcdvqGQAAAAYdEVYdFNvZnR3YXJlAHBhaW50Lm5ldCA0LjEuNWRHWFIAAAHSSURBVGhD7ZhPq0xRGMf7fV4oKQsLC0VZyIJZsGCKUrIwUxYWFmZhwYJZWbBQyEKyMJOFLBRmIQsLhSwUIj3vU+dxz2nuPfeeM+fM3HOr7/qfc+ac9z/v2T3nPa84Zf9/U58E+rL5s+rY80eL2gC/gN/Ae+AmcAk4A6wD34F14BtwB7gD3AauAWeA18Ah4CgwB1yQ+tPAO+A4cAi4Ie2fA4eAI8BxYAl4DpwEzgMXgEfAS+A6sAa8Ai4Cz4ArwFPgKnAeWAGeAe81f+3A94D7wE1gCXgJnAAuAceAN8Ax4AhwA9gAXgCngBPAFf1eA/4AR4EDwDFgE3gO3AbeACeBQ8A94AFwH7gHXAHWgaPAV+AhcAN4BjwFfgKPgE+a/yRwCPgAvAaOABeBbeAJ8BI4DBwA9gFfgUfATeA0cBQ4ABwGtgP3gffAK+AS8Fq/d4F1YAU4AhwANoDzwFXgI3Bdv7eAt8AR4ABwErgDXAUeA6eBo8BD4AlwEbgIfAPeAK80f8/AReAOcBc4AJwFrgMngEPAHuALsAIcAvYAB4EjwFPgBnASWAGuAS+AM8D/W2AJeADcBNY+X+2fAv2nQJ8E+iTQPwV5d/8P/0/Z/NlS0r/f5P3vI2wI2gAAAABJRU5ErkJggg==";
  final bytes = base64Decode(base64Png);
  final file = File('android/app/src/main/res/drawable/ic_notification.png');
  file.createSync(recursive: true);
  file.writeAsBytesSync(bytes);
  print('Icon generated and saved to ${file.path}');
}
