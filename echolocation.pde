// Final Project: echo-location
// PAT 204 | Natalie Ramirez
//
// Note:
// Since Max sound is not connected yet, the target is partially
// visually revealed as you get closer so the game is still playable.
// Later when audio is working, it will be fully hidden.

// OSC Imports
import oscP5.*;
import netP5.*;

// =========================
// OSC
// =========================
OscP5 oscP5;
NetAddress maxAddress;

boolean prevFlyPowerCollected = false;
boolean prevFlyingActive = false;
boolean prevFoundTarget = false;
boolean prevFailedMap = false;

// =========================
// SCENES
// =========================
final int TITLE = 0;
final int INSTRUCTIONS = 1;
final int MAP_SELECT = 2;
final int GAMEPLAY = 3;
final int WIN = 4;
final int LOSE = 5;

int scene = TITLE;

// =========================
// MAP IDS
// =========================
final int MAP_SIGNAL = 1;
final int MAP_CITY = 2;
final int MAP_METRO = 3;

int currentMap = MAP_SIGNAL;


// =========================
// PROGRESSION
// =========================
boolean map1Unlocked = true;
boolean map2Unlocked = false;
boolean map3Unlocked = false;

boolean map1Complete = false;
boolean map2Complete = false;
boolean map3Complete = false;


// =========================
// UI
// =========================
PFont uiFont;

float btnW = 260;
float btnH = 56;
float cardW = 300;
float cardH = 150;


// =========================
// PLAYER / CAMERA
// =========================
float playerX, playerY, playerZ;
float yaw = 0;
float pitch = 0;

float moveSpeed = 5.0;
float turnSpeed = 0.03;
float lookSpeed = 0.02;
float flySpeed = 4.5;
float playerRadius = 34;

boolean wPressed = false;
boolean sPressed = false;
boolean aPressed = false;
boolean dPressed = false;

boolean leftPressed = false;
boolean rightPressed = false;
boolean upPressed = false;
boolean downPressed = false;

boolean spacePressed = false;
boolean shiftPressed = false;


// =========================
// WORLD / ROOM
// =========================
float roomW = 1800;
float roomH = 650;
float roomD = 1800;

float eyeHeight = 80;
float groundY;
float ceilingY;
float horizontalMargin = 60;

color bgColor;
color accentColor;
color accentColor2;
color targetColor;
color gridColor;
color fogColor;


// =========================
// TARGET / GAMEPLAY
// =========================
float targetX, targetY, targetZ;
float targetReachRadius = 52;
boolean foundTarget = false;

boolean showTargetDebug = false;
float targetRevealDistance = 380;


// =========================
// FLYING POWER-UP
// =========================
float flyOrbX, flyOrbY, flyOrbZ;
float flyOrbRadius = 24;
boolean flyPowerCollected = false;
boolean flyingActive = false;

int lastSpaceTapTime = 0;
int doubleTapWindow = 320;


// =========================
// TIMER / RESULT
// =========================
int mapStartTime = 0;
int mapTimeLimitMs = 90000;
boolean failedMap = false;
String loseReason = "Signal lost.";
String winText = "Signal Found";


// =========================
// MAP 2 - CITY DATA
// =========================
int cityBuildingCount = 28;
float[] cityBX = new float[cityBuildingCount];
float[] cityBZ = new float[cityBuildingCount];
float[] cityBW = new float[cityBuildingCount];
float[] cityBD = new float[cityBuildingCount];
float[] cityBH = new float[cityBuildingCount];


// =========================
// MAP 3 - METRO DATA
// =========================
float metroTrackCenterZ = 0;
float metroTrackHalfWidth = 150;

float metroNorthPlatformZ = -330;
float metroSouthPlatformZ = 330;
float metroPlatformDepth = 260;
float metroPlatformHeight = 28;
float metroPlatformTopY = 0;

float trainX = -2000;
float trainY = 0;
float trainZ = 0;
float trainSpeed = 16;
float trainLength = 520;
float trainWidth = 120;
float trainHeight = 110;

boolean trainActive = true;
int lastTrainResetTime = 0;
int trainCooldownMs = 6500;

int metroPillarCount = 11;
float[] metroPillarX = new float[metroPillarCount];
float[] metroPillarZ = new float[metroPillarCount * 2];


// =========================
// MISC FX
// =========================
float scanlineOffset = 0;


// ============================================================
// SETUP
// ============================================================
void setup() {
  fullScreen(P3D);
  smooth(8);
  uiFont = createFont("Arial", 20);
  textFont(uiFont);
  rectMode(CORNER);
  noCursor();

  initMetroPillarData();

  // OSC setup
  oscP5 = new OscP5(this, 12000);               // Processing receive port (reserved for later if needed)
  maxAddress = new NetAddress("127.0.0.1", 7400); // Max listening port
}


// ============================================================
// DRAW
// ============================================================
void draw() {
  background(0);

  switch(scene) {
  case TITLE:
    drawTitleScene();
    break;
  case INSTRUCTIONS:
    drawInstructionsScene();
    break;
  case MAP_SELECT:
    drawMapSelectScene();
    break;
  case GAMEPLAY:
    runGameplayScene();
    break;
  case WIN:
    drawWinScene();
    break;
  case LOSE:
    drawLoseScene();
    break;
  }

  sendSceneState();
  drawCustomCursor();
}


// ============================================================
// OSC HELPERS
// ============================================================
void sendGameAudioData() {
  if (scene != GAMEPLAY) return;

  float d = dist(playerX, playerY, playerZ, targetX, targetY, targetZ);

  float dx = targetX - playerX;
  float dz = targetZ - playerZ;

  // Angle from player to target in world space
  float targetAngle = atan2(dz, dx);

  // Relative angle based on where the player is facing
  float relativeAngle = targetAngle - yaw;

  while (relativeAngle > PI) relativeAngle -= TWO_PI;
  while (relativeAngle < -PI) relativeAngle += TWO_PI;

  float trainDistance = abs(playerX - trainX);

  OscMessage msg = new OscMessage("/game");

  // 17 values total, in this exact order:
  msg.add(currentMap);                              // 1  int
  msg.add(playerX);                                 // 2  float
  msg.add(playerY);                                 // 3  float
  msg.add(playerZ);                                 // 4  float
  msg.add(targetX);                                 // 5  float
  msg.add(targetY);                                 // 6  float
  msg.add(targetZ);                                 // 7  float
  msg.add(d);                                       // 8  float distance to target
  msg.add(relativeAngle);                           // 9  float -PI to PI
  msg.add(yaw);                                     // 10 float
  msg.add(pitch);                                   // 11 float
  msg.add(flyPowerCollected ? 1 : 0);               // 12 int
  msg.add(flyingActive ? 1 : 0);                    // 13 int
  msg.add(foundTarget ? 1 : 0);                     // 14 int
  msg.add(failedMap ? 1 : 0);                       // 15 int
  msg.add(currentMap == MAP_METRO ? trainX : 0);    // 16 float
  msg.add(currentMap == MAP_METRO ? trainDistance : 99999); // 17 float

  oscP5.send(msg, maxAddress);
}

void sendAudioEvent(String eventName) {
  OscMessage msg = new OscMessage("/event");
  msg.add(eventName);
  oscP5.send(msg, maxAddress);
}

void sendSceneState() {
  OscMessage msg = new OscMessage("/scene");
  msg.add(scene);
  oscP5.send(msg, maxAddress);
}

void sendSceneNow(int sceneValue) {
  OscMessage msg = new OscMessage("/scene");
  msg.add(sceneValue);
  oscP5.send(msg, maxAddress);
}

void checkAndSendAudioEvents() {
  if (flyPowerCollected && !prevFlyPowerCollected) {
    sendAudioEvent("orb_collected");
  }

  if (flyingActive && !prevFlyingActive) {
    sendAudioEvent("flight_on");
  }

  if (!flyingActive && prevFlyingActive) {
    sendAudioEvent("flight_off");
  }

  if (foundTarget && !prevFoundTarget) {
    sendAudioEvent("win");
  }

  if (failedMap && !prevFailedMap) {
    sendAudioEvent("lose");
  }

  prevFlyPowerCollected = flyPowerCollected;
  prevFlyingActive = flyingActive;
  prevFoundTarget = foundTarget;
  prevFailedMap = failedMap;
}


// ============================================================
// PROGRESSION RESET
// ============================================================
void resetAllMapProgress() {
  map1Unlocked = true;
  map2Unlocked = false;
  map3Unlocked = false;

  map1Complete = false;
  map2Complete = false;
  map3Complete = false;

  currentMap = MAP_SIGNAL;
  scene = TITLE;
}


// ============================================================
// TITLE SCENE
// ============================================================
void drawTitleScene() {
  rectMode(CORNER);
  background(2, 6, 12);
  drawMenuBackground();

  textAlign(CENTER, CENTER);

  fill(20, 255, 180);
  textSize(64);
  text("echo-location", width/2, 160);

  fill(150, 220, 255);
  textSize(18);
  text("navigate the space // follow the sound // find the target", width/2, 215);

  float playX = width/2 - btnW/2;
  float playY = 300;
  float instX = width/2 - btnW/2;
  float instY = 380;
  float resetX = width/2 - btnW/2;
  float resetY = 460;

  drawButton(playX, playY, btnW, btnH, "PLAY", color(10, 40, 50), color(20, 255, 180));
  drawButton(instX, instY, btnW, btnH, "HOW TO PLAY", color(20, 20, 45), color(120, 180, 255));
  drawButton(resetX, resetY, btnW, btnH, "RESET ALL MAPS", color(45, 14, 22), color(255, 110, 130));

  fill(120);
  textSize(15);
  text("mouse or keyboard supported", width/2, 560);

  fill(80, 255, 180, 100);
  textSize(14);
  text("ENTER = play    I = instructions    X = reset all maps", width/2, 595);
}


// ============================================================
// INSTRUCTIONS SCENE
// ============================================================
void drawInstructionsScene() {
  rectMode(CORNER);
  background(2, 6, 12);
  drawMenuBackground();

  textAlign(CENTER, TOP);
  fill(255);
  textSize(42);
  text("HOW TO PLAY", width/2, 70);

  textSize(20);
  fill(190, 220, 255);
  text(
    "You are searching for a hidden signal source.\n\n" +
    "Each map is a different signal environment:\n" +
    "Map 1: clean signal\n" +
    "Map 2: city interference\n" +
    "Map 3: metro disruption\n\n" +
    "Controls:\n" +
    "W / S = move forward / back\n" +
    "A / D = strafe left / right\n" +
    "Arrow keys = look around\n" +
    "T = toggle target debug visibility\n" +
    "M = return to map select during a level\n" +
    "R = restart current map\n\n" +
    "Flying power-up:\n" +
    "Touch the green orb to unlock flight\n" +
    "Double tap SPACE to turn flight on/off\n" +
    "While flying: hold SPACE to go up, hold SHIFT to go down\n\n" +
    "Reach the signal before the timer runs out.",
    width/2, 160
    );

  float backX = width/2 - btnW/2;
  float backY = height - 120;
  drawButton(backX, backY, btnW, btnH, "BACK", color(20, 20, 45), color(120, 180, 255));
}


// ============================================================
// MAP SELECT SCENE
// ============================================================
void drawMapSelectScene() {
  rectMode(CORNER);
  background(2, 6, 12);
  drawMenuBackground();

  textAlign(CENTER, CENTER);
  fill(255);
  textSize(42);
  text("SELECT MAP", width/2, 90);

  fill(140, 180, 220);
  textSize(18);
  text("Finish each map to unlock the next one.", width/2, 130);

  float gap = 36;
  float totalW = cardW * 3 + gap * 2;
  float startX = width/2 - totalW/2;
  float y = 240;

  drawMapCard(
    startX,
    y,
    cardW,
    cardH,
    "MAP 1",
    "SIGNAL FIELD",
    "Open signal plane\nMinimal interference",
    color(0, 255, 180),
    map1Unlocked,
    map1Complete
    );

  drawMapCard(
    startX + cardW + gap,
    y,
    cardW,
    cardH,
    "MAP 2",
    "NEON GRID CITY",
    "Cyberpunk cityscape\nDense visual noise",
    color(255, 80, 220),
    map2Unlocked,
    map2Complete
    );

  drawMapCard(
    startX + (cardW + gap) * 2,
    y,
    cardW,
    cardH,
    "MAP 3",
    "METRO SYSTEM",
    "Train interference\nIndustrial disruption",
    color(255, 180, 80),
    map3Unlocked,
    map3Complete
    );

  float backX = width/2 - btnW/2;
  float backY = height - 120;
  drawButton(backX, backY, btnW, btnH, "BACK TO TITLE", color(20, 20, 45), color(120, 180, 255));
}


// ============================================================
// GAMEPLAY SCENE
// ============================================================
void runGameplayScene() {
  updateGameplay();

  // Send continuous OSC data + triggered events to Max
  sendGameAudioData();
  checkAndSendAudioEvents();

  drawGameplayWorld();
  drawGameplayHUD();

  if (foundTarget) {
    handleMapWin();
  }

  if (failedMap) {
    scene = LOSE;
  }
}


// ============================================================
// WIN SCENE
// ============================================================
void drawWinScene() {
  rectMode(CORNER);
  background(2, 10, 15);
  drawMenuBackground();

  textAlign(CENTER, CENTER);
  fill(255, 230, 180);
  textSize(52);
  text("SIGNAL CAPTURED", width/2, 180);

  fill(180, 220, 255);
  textSize(20);
  text(winText, width/2, 235);

  float replayX = width/2 - btnW/2;
  float replayY = 340;
  float selectX = width/2 - btnW/2;
  float selectY = 420;

  drawButton(replayX, replayY, btnW, btnH, "REPLAY MAP", color(35, 25, 10), color(255, 180, 80));
  drawButton(selectX, selectY, btnW, btnH, "MAP SELECT", color(20, 20, 45), color(120, 180, 255));

  if (currentMap == MAP_SIGNAL && map2Unlocked) {
    drawButton(width/2 - btnW/2, 500, btnW, btnH, "NEXT MAP", color(20, 30, 50), color(255, 80, 220));
  } else if (currentMap == MAP_CITY && map3Unlocked) {
    drawButton(width/2 - btnW/2, 500, btnW, btnH, "NEXT MAP", color(20, 30, 50), color(255, 180, 80));
  }
}


// ============================================================
// LOSE SCENE
// ============================================================
void drawLoseScene() {
  rectMode(CORNER);
  background(12, 4, 6);
  drawMenuBackground();

  textAlign(CENTER, CENTER);
  fill(255, 100, 120);
  textSize(52);
  text("SIGNAL LOST", width/2, 180);

  fill(255, 210, 210);
  textSize(20);
  text(loseReason, width/2, 235);

  float retryX = width/2 - btnW/2;
  float retryY = 360;
  float selectX = width/2 - btnW/2;
  float selectY = 440;

  drawButton(retryX, retryY, btnW, btnH, "RETRY MAP", color(50, 15, 20), color(255, 100, 120));
  drawButton(selectX, selectY, btnW, btnH, "MAP SELECT", color(20, 20, 45), color(120, 180, 255));
}


// ============================================================
// START MAP
// ============================================================
void startMap(int mapId) {
  currentMap = mapId;
  scene = GAMEPLAY;

  wPressed = sPressed = aPressed = dPressed = false;
  leftPressed = rightPressed = upPressed = downPressed = false;
  spacePressed = false;
  shiftPressed = false;

  foundTarget = false;
  failedMap = false;
  flyingActive = false;
  flyPowerCollected = false;
  showTargetDebug = false;
  loseReason = "Signal lost.";
  winText = "Signal Found";
  lastSpaceTapTime = 0;

  if (currentMap == MAP_SIGNAL) {
    roomW = 1800;
    roomH = 650;
    roomD = 1800;
    mapTimeLimitMs = 90000;

    bgColor = color(2, 14, 20);
    accentColor = color(0, 255, 180);
    accentColor2 = color(100, 180, 255);
    targetColor = color(255, 205, 90);
    gridColor = color(0, 120, 110);
    fogColor = color(0, 60, 60);
  } else if (currentMap == MAP_CITY) {
    roomW = 2400;
    roomH = 900;
    roomD = 2400;
    mapTimeLimitMs = 120000;

    bgColor = color(12, 4, 22);
    accentColor = color(255, 80, 220);
    accentColor2 = color(80, 180, 255);
    targetColor = color(255, 220, 90);
    gridColor = color(120, 40, 120);
    fogColor = color(40, 0, 60);
  } else if (currentMap == MAP_METRO) {
    roomW = 2600;
    roomH = 700;
    roomD = 1600;
    mapTimeLimitMs = 120000;

    bgColor = color(16, 10, 4);
    accentColor = color(255, 180, 80);
    accentColor2 = color(100, 220, 255);
    targetColor = color(255, 240, 130);
    gridColor = color(120, 70, 30);
    fogColor = color(60, 30, 0);
  }

  groundY = roomH/2 - eyeHeight;
  ceilingY = -roomH/2 + 40;
  metroPlatformTopY = groundY - eyeHeight;

  playerX = 0;
  playerY = groundY;
  playerZ = 0;
  yaw = -HALF_PI;
  pitch = 0;

  if (currentMap == MAP_METRO) {
    // Spawn on the floor / tracks so the player has to move immediately.
    playerX = -420;
    playerY = groundY;
    playerZ = 0;
    yaw = 0;
    pitch = 0;
  }

  spawnTargetForMap();
  spawnFlyOrbForMap();

  if (currentMap == MAP_CITY) {
    generateCityBuildings();
  }
  if (currentMap == MAP_METRO) {
    // Train starts close enough that the player has to get out of the way.
    trainX = -1700;
    trainY = groundY + 8;
    trainZ = metroTrackCenterZ;
    lastTrainResetTime = millis() - trainCooldownMs;
  }

  mapStartTime = millis();

  // Reset previous-state trackers so event messages fire correctly
  prevFlyPowerCollected = flyPowerCollected;
  prevFlyingActive = flyingActive;
  prevFoundTarget = foundTarget;
  prevFailedMap = failedMap;
}


// ============================================================
// SPAWN TARGET
// ============================================================
void spawnTargetForMap() {
  float margin = 180;

  if (currentMap == MAP_SIGNAL) {
    targetX = random(-roomW/2 + margin, roomW/2 - margin);
    targetY = groundY;
    targetZ = random(-roomD/2 + margin, roomD/2 - margin);
  } else if (currentMap == MAP_CITY) {
    targetX = random(-roomW/2 + margin, roomW/2 - margin);
    targetY = groundY;
    targetZ = random(-roomD/2 + margin, roomD/2 - margin);
  } else if (currentMap == MAP_METRO) {
    // Put the target on the raised platform so flight is required.
    targetX = 640;
    targetY = metroPlatformTopY - 24;
    targetZ = metroNorthPlatformZ;
  }

  while (currentMap != MAP_METRO && dist(0, groundY, 0, targetX, targetY, targetZ) < 320) {
    targetX = random(-roomW/2 + margin, roomW/2 - margin);
    targetZ = random(-roomD/2 + margin, roomD/2 - margin);
  }
}


// ============================================================
// SPAWN FLY ORB
// ============================================================
void spawnFlyOrbForMap() {
  float margin = 180;

  if (currentMap == MAP_SIGNAL) {
    flyOrbX = random(-roomW/2 + margin, roomW/2 - margin);
    flyOrbY = groundY;
    flyOrbZ = random(-roomD/2 + margin, roomD/2 - margin);
  } else if (currentMap == MAP_CITY) {
    flyOrbX = random(-roomW/2 + margin, roomW/2 - margin);
    flyOrbY = groundY;
    flyOrbZ = random(-roomD/2 + margin, roomD/2 - margin);
  } else if (currentMap == MAP_METRO) {
    // Put the flying orb on the floor.
    flyOrbX = 460;
    flyOrbY = groundY;
    flyOrbZ = 0;
  }

  while (currentMap != MAP_METRO &&
    (dist(0, groundY, 0, flyOrbX, flyOrbY, flyOrbZ) < 240 ||
    dist(targetX, targetY, targetZ, flyOrbX, flyOrbY, flyOrbZ) < 220)) {

    flyOrbX = random(-roomW/2 + margin, roomW/2 - margin);
    flyOrbZ = random(-roomD/2 + margin, roomD/2 - margin);
  }
}


// ============================================================
// GENERATE CITY BUILDINGS
// ============================================================
void generateCityBuildings() {
  for (int i = 0; i < cityBuildingCount; i++) {
    boolean placed = false;

    while (!placed) {
      cityBX[i] = random(-roomW/2 + 220, roomW/2 - 220);
      cityBZ[i] = random(-roomD/2 + 220, roomD/2 - 220);
      cityBW[i] = random(120, 220);
      cityBD[i] = random(120, 220);
      cityBH[i] = random(220, 620);

      boolean tooCloseToSpawn = dist(0, 0, cityBX[i], cityBZ[i]) < 260;
      boolean tooCloseToTarget = dist(targetX, targetZ, cityBX[i], cityBZ[i]) < 220;
      boolean overlap = false;

      for (int j = 0; j < i; j++) {
        if (abs(cityBX[i] - cityBX[j]) < (cityBW[i] + cityBW[j]) * 0.55 &&
          abs(cityBZ[i] - cityBZ[j]) < (cityBD[i] + cityBD[j]) * 0.55) {
          overlap = true;
          break;
        }
      }

      if (!tooCloseToSpawn && !tooCloseToTarget && !overlap) {
        placed = true;
      }
    }
  }
}


// ============================================================
// INIT METRO PILLARS
// ============================================================
void initMetroPillarData() {
  for (int i = 0; i < metroPillarCount; i++) {
    metroPillarX[i] = (i - 5) * 220;
  }
  for (int i = 0; i < metroPillarCount; i++) {
    metroPillarZ[i] = metroNorthPlatformZ;
    metroPillarZ[i + metroPillarCount] = metroSouthPlatformZ;
  }
}


// ============================================================
// UPDATE GAMEPLAY
// ============================================================
void updateGameplay() {
  int elapsed = millis() - mapStartTime;
  if (elapsed >= mapTimeLimitMs) {
    failedMap = true;
    loseReason = "Time expired. The signal collapsed.";
    return;
  }

  if (leftPressed) yaw -= turnSpeed;
  if (rightPressed) yaw += turnSpeed;
  if (upPressed) pitch -= lookSpeed;
  if (downPressed) pitch += lookSpeed;
  pitch = constrain(pitch, -1.1, 1.1);

  float forwardX = cos(yaw);
  float forwardZ = sin(yaw);

  float strafeX = cos(yaw + HALF_PI);
  float strafeZ = sin(yaw + HALF_PI);

  float oldX = playerX;
  float oldY = playerY;
  float oldZ = playerZ;

  float nextX = playerX;
  float nextZ = playerZ;
  float nextY = playerY;

  if (wPressed) {
    nextX += forwardX * moveSpeed;
    nextZ += forwardZ * moveSpeed;
  }
  if (sPressed) {
    nextX -= forwardX * moveSpeed;
    nextZ -= forwardZ * moveSpeed;
  }
  if (aPressed) {
    nextX -= strafeX * moveSpeed;
    nextZ -= strafeZ * moveSpeed;
  }
  if (dPressed) {
    nextX += strafeX * moveSpeed;
    nextZ += strafeZ * moveSpeed;
  }

  if (flyingActive) {
    if (spacePressed) nextY -= flySpeed;
    if (shiftPressed) nextY += flySpeed;
  } else {
    nextY = groundY;
  }

  nextX = constrain(nextX, -roomW/2 + horizontalMargin, roomW/2 - horizontalMargin);
  nextZ = constrain(nextZ, -roomD/2 + horizontalMargin, roomD/2 - horizontalMargin);
  nextY = constrain(nextY, ceilingY, groundY);

  playerX = nextX;
  playerZ = nextZ;
  playerY = nextY;

  resolveMapCollisions(oldX, oldZ, oldY);

  if (!flyPowerCollected) {
    float orbDist = dist(playerX, playerY, playerZ, flyOrbX, flyOrbY, flyOrbZ);
    if (orbDist < 48) {
      flyPowerCollected = true;
    }
  }

  if (currentMap == MAP_METRO) {
    updateMetroTrain();
    checkMetroTrainCollision();
  }

  float d = dist(playerX, playerY, playerZ, targetX, targetY, targetZ);
  if (d < targetReachRadius) {
    foundTarget = true;
  }
}


// ============================================================
// COLLISION RESOLUTION
// ============================================================
void resolveMapCollisions(float oldX, float oldZ, float oldY) {
  if (currentMap == MAP_CITY) {
    resolveCityBuildingCollisions(oldX, oldZ);
  } else if (currentMap == MAP_METRO) {
    resolveMetroObjectCollisions(oldX, oldZ, oldY);
  }
}

void resolveCityBuildingCollisions(float oldX, float oldZ) {
  for (int i = 0; i < cityBuildingCount; i++) {
    float halfW = cityBW[i] / 2.0 + playerRadius;
    float halfD = cityBD[i] / 2.0 + playerRadius;

    boolean insideX = abs(playerX - cityBX[i]) < halfW;
    boolean insideZ = abs(playerZ - cityBZ[i]) < halfD;

    if (insideX && insideZ) {
      float dx = playerX - cityBX[i];
      float dz = playerZ - cityBZ[i];

      float overlapX = halfW - abs(dx);
      float overlapZ = halfD - abs(dz);

      if (overlapX < overlapZ) {
        if (dx > 0) playerX += overlapX;
        else playerX -= overlapX;
      } else {
        if (dz > 0) playerZ += overlapZ;
        else playerZ -= overlapZ;
      }
    }
  }

  playerX = constrain(playerX, -roomW/2 + horizontalMargin, roomW/2 - horizontalMargin);
  playerZ = constrain(playerZ, -roomD/2 + horizontalMargin, roomD/2 - horizontalMargin);
}

void resolveMetroObjectCollisions(float oldX, float oldZ, float oldY) {
  float pillarHalf = 18 + playerRadius;

  for (int i = 0; i < metroPillarCount; i++) {
    resolveBoxCollision(metroPillarX[i], metroNorthPlatformZ, pillarHalf, pillarHalf);
    resolveBoxCollision(metroPillarX[i], metroSouthPlatformZ, pillarHalf, pillarHalf);
  }

  // Grounded players cannot walk onto the raised platforms.
  if (!flyingActive) {
    float platformHalfX = roomW / 2.0;
    float platformHalfZ = metroPlatformDepth / 2.0 + playerRadius;

    resolveTopOnlyPlatformCollision(0, metroNorthPlatformZ, platformHalfX, platformHalfZ, -215, oldZ);
    resolveTopOnlyPlatformCollision(0, metroSouthPlatformZ, platformHalfX, platformHalfZ, 215, oldZ);
  }

  // If flying and directly over a platform, snap to its top when descending onto it.
  if (flyingActive) {
    resolveMetroLandingOnPlatform(metroNorthPlatformZ);
    resolveMetroLandingOnPlatform(metroSouthPlatformZ);
  }

  playerX = constrain(playerX, -roomW/2 + horizontalMargin, roomW/2 - horizontalMargin);
  playerZ = constrain(playerZ, -roomD/2 + horizontalMargin, roomD/2 - horizontalMargin);
  playerY = constrain(playerY, ceilingY, groundY);
}

void resolveBoxCollision(float cx, float cz, float halfW, float halfD) {
  boolean insideX = abs(playerX - cx) < halfW;
  boolean insideZ = abs(playerZ - cz) < halfD;

  if (insideX && insideZ) {
    float dx = playerX - cx;
    float dz = playerZ - cz;

    float overlapX = halfW - abs(dx);
    float overlapZ = halfD - abs(dz);

    if (overlapX < overlapZ) {
      if (dx > 0) playerX += overlapX;
      else playerX -= overlapX;
    } else {
      if (dz > 0) playerZ += overlapZ;
      else playerZ -= overlapZ;
    }
  }
}

void resolveTopOnlyPlatformCollision(float cx, float cz, float halfW, float halfD, float edgeZ, float oldZ) {
  boolean withinX = abs(playerX - cx) < halfW;
  boolean insideBand = abs(playerZ - cz) < halfD;

  if (withinX && insideBand) {
    if (cz < 0) {
      if (oldZ > edgeZ && playerZ <= edgeZ + playerRadius) {
        playerZ = edgeZ + playerRadius;
      }
    } else {
      if (oldZ < edgeZ && playerZ >= edgeZ - playerRadius) {
        playerZ = edgeZ - playerRadius;
      }
    }
  }
}

void resolveMetroLandingOnPlatform(float platformZ) {
  boolean withinX = abs(playerX) < roomW / 2.0;
  boolean withinZ = abs(playerZ - platformZ) < metroPlatformDepth / 2.0 - 12;

  if (withinX && withinZ) {
    // Allow a flying player to settle onto the platform top.
    if (playerY > metroPlatformTopY - 40 && playerY < metroPlatformTopY + 8) {
      playerY = metroPlatformTopY;
    }
  }
}


// ============================================================
// UPDATE METRO TRAIN
// ============================================================
void updateMetroTrain() {
  trainX += trainSpeed;

  if (trainX > roomW/2 + trainLength) {
    if (millis() - lastTrainResetTime > trainCooldownMs) {
      trainX = -roomW/2 - trainLength;
      lastTrainResetTime = millis();
    }
  }
}


// ============================================================
// CHECK METRO COLLISION
// ============================================================
void checkMetroTrainCollision() {
  boolean onTracks = abs(playerZ - metroTrackCenterZ) < metroTrackHalfWidth + 10;
  boolean trainNearX = playerX > trainX - trainLength/2 && playerX < trainX + trainLength/2;
  boolean trainActiveHere = trainX > -roomW/2 - 200 && trainX < roomW/2 + 200;
  boolean notHighEnough = playerY > groundY - 120;

  if (onTracks && trainNearX && trainActiveHere && notHighEnough) {
    failedMap = true;
    loseReason = "You were hit by the train.";
  }
}


// ============================================================
// DRAW GAMEPLAY WORLD
// ============================================================
void drawGameplayWorld() {
  background(bgColor);

  setGameplayCamera();

  lights();
  ambientLight(45, 45, 55);
  directionalLight(110, 120, 150, -0.4, 0.7, -0.5);

  if (currentMap == MAP_SIGNAL) {
    drawSignalFieldMap();
  } else if (currentMap == MAP_CITY) {
    drawNeonCityMap();
  } else if (currentMap == MAP_METRO) {
    drawMetroMap();
  }

  drawTarget();
  drawFlyOrb();
}


// ============================================================
// CAMERA
// ============================================================
void setGameplayCamera() {
  float lookX = cos(yaw) * cos(pitch);
  float lookY = sin(pitch);
  float lookZ = sin(yaw) * cos(pitch);

  camera(
    playerX, playerY, playerZ,
    playerX + lookX, playerY + lookY, playerZ + lookZ,
    0, 1, 0
    );

  perspective(PI/3.0, float(width)/float(height), 1, 8000);
}


// ============================================================
// MAP 1 - SIGNAL FIELD
// ============================================================
void drawSignalFieldMap() {
  drawGroundPlane(color(4, 14, 22), gridColor);
  drawBoundaryLines(accentColor);
  drawSignalParticles(130, accentColor);

  for (int i = -3; i <= 3; i++) {
    pushMatrix();
    translate(i * 220, groundY - 120, -500 + sin(frameCount * 0.02 + i) * 120);
    stroke(accentColor, 90);
    line(0, -120, 0, 0, 120, 0);
    popMatrix();
  }
}


// ============================================================
// MAP 2 - NEON GRID CITY
// ============================================================
void drawNeonCityMap() {
  drawGroundPlane(color(10, 4, 18), gridColor);
  drawBoundaryLines(accentColor);
  drawSignalParticles(90, accentColor2);

  stroke(120, 40, 120, 100);
  for (float z = -roomD/2; z <= roomD/2; z += 260) {
    line(-roomW/2, groundY - 1, z, roomW/2, groundY - 1, z);
  }

  for (int i = 0; i < cityBuildingCount; i++) {
    drawCityBuilding(cityBX[i], cityBZ[i], cityBW[i], cityBD[i], cityBH[i], i);
  }

  for (int i = 0; i < 10; i++) {
    float x = -roomW/2 + 180 + i * 240;
    float z = -roomD/2 + 200 + (i % 2) * 280;
    pushMatrix();
    translate(x, groundY - 170, z);
    stroke(255, 80, 220, 120);
    line(0, -120, 0, 0, 120, 0);
    noStroke();
    fill(80, 200, 255, 70);
    box(18, 90 + 20*sin(frameCount * 0.04 + i), 18);
    popMatrix();
  }
}


// ============================================================
// MAP 3 - METRO
// ============================================================
void drawMetroMap() {
  drawMetroTunnel();
  drawMetroPlatforms();
  drawMetroPillars();
  drawSignalParticles(60, accentColor2);
  drawMetroTrain();
}


// ============================================================
// COMMON WORLD ELEMENTS
// ============================================================
void drawGroundPlane(color floorColor, color lineColor) {
  pushMatrix();
  translate(0, groundY + eyeHeight, 0);
  rotateX(HALF_PI);
  noStroke();
  fill(floorColor);
  rectMode(CENTER);
  rect(0, 0, roomW, roomD);
  popMatrix();

  stroke(lineColor, 90);
  strokeWeight(1);

  for (float x = -roomW/2; x <= roomW/2; x += 80) {
    line(x, groundY + eyeHeight - 1, -roomD/2, x, groundY + eyeHeight - 1, roomD/2);
  }
  for (float z = -roomD/2; z <= roomD/2; z += 80) {
    line(-roomW/2, groundY + eyeHeight - 1, z, roomW/2, groundY + eyeHeight - 1, z);
  }
}


void drawBoundaryLines(color c) {
  stroke(c, 80);
  strokeWeight(2);

  line(-roomW/2, groundY, -roomD/2, roomW/2, groundY, -roomD/2);
  line(-roomW/2, groundY, roomD/2, roomW/2, groundY, roomD/2);
  line(-roomW/2, groundY, -roomD/2, -roomW/2, groundY, roomD/2);
  line(roomW/2, groundY, -roomD/2, roomW/2, groundY, roomD/2);

  float h = roomH - 140;
  line(-roomW/2, groundY, -roomD/2, -roomW/2, groundY - h, -roomD/2);
  line(roomW/2, groundY, -roomD/2, roomW/2, groundY - h, -roomD/2);
  line(-roomW/2, groundY, roomD/2, -roomW/2, groundY - h, roomD/2);
  line(roomW/2, groundY, roomD/2, roomW/2, groundY - h, roomD/2);
}


void drawSignalParticles(int count, color c) {
  noStroke();
  for (int i = 0; i < count; i++) {
    float x = map(noise(i * 0.23, frameCount * 0.004), 0, 1, -roomW/2 + 40, roomW/2 - 40);
    float y = map(noise(i * 0.31 + 100, frameCount * 0.005), 0, 1, ceilingY + 20, groundY - 10);
    float z = map(noise(i * 0.19 + 300, frameCount * 0.0045), 0, 1, -roomD/2 + 40, roomD/2 - 40);
    float s = map(noise(i * 0.17 + 500, frameCount * 0.01), 0, 1, 3, 9);

    pushMatrix();
    translate(x, y, z);
    fill(c, 30);
    sphereDetail(4);
    sphere(s);
    popMatrix();
  }
}


// ============================================================
// CITY BUILDING DRAW
// ============================================================
void drawCityBuilding(float x, float z, float w, float d, float h, int idx) {
  pushMatrix();
  translate(x, groundY + eyeHeight - h/2, z);

  noStroke();
  fill(12, 8, 25);
  box(w, h, d);

  stroke(255, 80, 220, 90);
  noFill();
  box(w + 4, h + 4, d + 4);

  stroke(80, 200, 255, 90);
  for (float yy = -h/2 + 20; yy < h/2 - 20; yy += 26) {
    line(-w/2, yy, -d/2, w/2, yy, -d/2);
    line(-w/2, yy, d/2, w/2, yy, d/2);
  }

  for (float xx = -w/2 + 20; xx < w/2 - 20; xx += 24) {
    line(xx, -h/2, -d/2, xx, h/2, -d/2);
    line(xx, -h/2, d/2, xx, h/2, d/2);
  }

  stroke(255, 120, 220, 130);
  line(0, -h/2, 0, 0, -h/2 - 80 - 30*sin(frameCount * 0.03 + idx), 0);

  popMatrix();
}


// ============================================================
// METRO DRAW
// ============================================================
void drawMetroTunnel() {
  pushMatrix();
  translate(0, groundY + eyeHeight, 0);
  rotateX(HALF_PI);
  noStroke();
  fill(18, 12, 8);
  rectMode(CENTER);
  rect(0, 0, roomW, roomD);
  popMatrix();

  pushMatrix();
  translate(-roomW/2, groundY - 200, 0);
  rotateY(HALF_PI);
  noStroke();
  fill(20, 14, 10);
  rectMode(CENTER);
  rect(0, 0, roomD, 420);
  popMatrix();

  pushMatrix();
  translate(roomW/2, groundY - 200, 0);
  rotateY(-HALF_PI);
  noStroke();
  fill(20, 14, 10);
  rectMode(CENTER);
  rect(0, 0, roomD, 420);
  popMatrix();

  pushMatrix();
  translate(0, ceilingY - 40, 0);
  rotateX(HALF_PI);
  noStroke();
  fill(16, 10, 8);
  rectMode(CENTER);
  rect(0, 0, roomW, roomD);
  popMatrix();
}


void drawMetroPlatforms() {
  // North platform
  pushMatrix();
  translate(0, groundY + eyeHeight - 14, metroNorthPlatformZ);
  noStroke();
  fill(50, 36, 20);
  box(roomW, 28, metroPlatformDepth);
  popMatrix();

  // South platform
  pushMatrix();
  translate(0, groundY + eyeHeight - 14, metroSouthPlatformZ);
  noStroke();
  fill(50, 36, 20);
  box(roomW, 28, metroPlatformDepth);
  popMatrix();

  // Track floor
  pushMatrix();
  translate(0, groundY + eyeHeight - 30, metroTrackCenterZ);
  noStroke();
  fill(12, 12, 12);
  box(roomW, 60, 260);
  popMatrix();

  stroke(160, 180, 200, 120);
  strokeWeight(3);
  line(-roomW/2, groundY + eyeHeight - 48, -45, roomW/2, groundY + eyeHeight - 48, -45);
  line(-roomW/2, groundY + eyeHeight - 48, 45, roomW/2, groundY + eyeHeight - 48, 45);

  stroke(255, 180, 80, 120);
  line(-roomW/2, groundY + eyeHeight - 1, -215, roomW/2, groundY + eyeHeight - 1, -215);
  line(-roomW/2, groundY + eyeHeight - 1, 215, roomW/2, groundY + eyeHeight - 1, 215);
}


void drawMetroPillars() {
  for (int i = 0; i < metroPillarCount; i++) {
    float x = metroPillarX[i];

    pushMatrix();
    translate(x, groundY - 90, metroNorthPlatformZ);
    noStroke();
    fill(26, 22, 18);
    box(36, 220, 36);
    popMatrix();

    pushMatrix();
    translate(x, groundY - 90, metroSouthPlatformZ);
    noStroke();
    fill(26, 22, 18);
    box(36, 220, 36);
    popMatrix();

    stroke(100, 220, 255, 90);
    line(x, groundY - 200, metroNorthPlatformZ, x, groundY + 20, metroNorthPlatformZ);
    line(x, groundY - 200, metroSouthPlatformZ, x, groundY + 20, metroSouthPlatformZ);
  }
}


void drawMetroTrain() {
  pushMatrix();
  translate(trainX, groundY - 40, trainZ);

  noStroke();
  fill(180, 220, 255, 70);
  box(trainLength, trainHeight, trainWidth);

  stroke(255, 240, 170, 120);
  for (float x = -trainLength/2 + 20; x < trainLength/2 - 20; x += 22) {
    line(x, -trainHeight/2 + 16, -trainWidth/2 - 1, x, trainHeight/2 - 16, -trainWidth/2 - 1);
    line(x, -trainHeight/2 + 16, trainWidth/2 + 1, x, trainHeight/2 - 16, trainWidth/2 + 1);
  }

  stroke(100, 220, 255, 120);
  for (float y = -trainHeight/2 + 14; y < trainHeight/2 - 14; y += 12) {
    line(-trainLength/2, y, -trainWidth/2 - 1, trainLength/2, y, -trainWidth/2 - 1);
    line(-trainLength/2, y, trainWidth/2 + 1, trainLength/2, y, trainWidth/2 + 1);
  }

  stroke(255, 200, 120, 100);
  line(trainLength/2, -10, 0, trainLength/2 + 100, -10, 0);

  popMatrix();
}


// ============================================================
// TARGET + POWERUP
// ============================================================
void drawTarget() {
  float d = dist(playerX, playerY, playerZ, targetX, targetY, targetZ);

  boolean reveal = showTargetDebug || foundTarget || d < targetRevealDistance;
  if (!reveal) return;

  float alphaFactor = 1.0;
  if (!showTargetDebug && !foundTarget) {
    alphaFactor = map(d, targetRevealDistance, 0, 0.08, 1.0);
    alphaFactor = constrain(alphaFactor, 0.08, 1.0);
  }

  pushMatrix();
  translate(targetX, targetY, targetZ);
  noStroke();

  fill(red(targetColor), green(targetColor), blue(targetColor), 180 * alphaFactor);
  sphereDetail(12);
  sphere(24);

  fill(255, 230, 150, 70 * alphaFactor);
  sphere(46);

  stroke(targetColor, 120 * alphaFactor);
  for (int i = 0; i < 8; i++) {
    float ang = TWO_PI / 8 * i + frameCount * 0.01;
    float rx = cos(ang) * 18;
    float rz = sin(ang) * 18;
    line(rx, -60, rz, rx, 60, rz);
  }

  popMatrix();
}


void drawFlyOrb() {
  if (flyPowerCollected) return;

  pushMatrix();
  translate(flyOrbX, flyOrbY, flyOrbZ);

  float pulse = 1.0 + 0.12 * sin(frameCount * 0.08);

  noStroke();
  fill(80, 255, 120, 190);
  sphereDetail(10);
  sphere(flyOrbRadius * pulse);

  fill(120, 255, 160, 60);
  sphere(flyOrbRadius * 1.9 * pulse);

  stroke(120, 255, 160, 100);
  line(0, -60, 0, 0, 60, 0);

  popMatrix();
}


// ============================================================
// HUD
// ============================================================
void drawGameplayHUD() {
  hint(DISABLE_DEPTH_TEST);
  camera();
  noLights();
  rectMode(CORNER);

  int elapsed = millis() - mapStartTime;
  int remaining = max(0, mapTimeLimitMs - elapsed);

  float seconds = remaining / 1000.0;

  noStroke();
  fill(0, 140);
  rect(18, 18, 420, 220, 12);

  fill(255);
  textAlign(LEFT, TOP);
  textSize(22);
  text(getMapName(currentMap), 34, 34);

  textSize(15);
  fill(190, 220, 255);
  text("Time Left: " + nf(seconds, 0, 1), 34, 72);
  text("T = target debug", 34, 108);
  text("R = restart map", 34, 132);
  text("M = map select", 34, 156);

  if (currentMap == MAP_METRO) {
    fill(255, 190, 120);
    text("Map 3 challenge: dodge the train, get the orb, then fly to the platform.", 34, 186);
  }

  textAlign(CENTER, CENTER);
  fill(accentColor);
  textSize(16);

  if (!flyPowerCollected) {
    text("Green orb = flight power-up", width/2, 48);
  } else if (!flyingActive) {
    text("Double tap SPACE to toggle flying", width/2, 48);
  } else {
    text("Flying // hold SPACE up // hold SHIFT down", width/2, 48);
  }

  hint(ENABLE_DEPTH_TEST);
}


// ============================================================
// WIN HANDLER
// ============================================================
void handleMapWin() {
  if (currentMap == MAP_SIGNAL) {
    map1Complete = true;
    map2Unlocked = true;
    winText = "Signal Field complete // Neon Grid City unlocked";
  } else if (currentMap == MAP_CITY) {
    map2Complete = true;
    map3Unlocked = true;
    winText = "Neon Grid City complete // Metro System unlocked";
  } else if (currentMap == MAP_METRO) {
    map3Complete = true;
    winText = "Metro System complete // All maps cleared";
  }

  scene = WIN;
}


// ============================================================
// MAP NAME
// ============================================================
String getMapName(int mapId) {
  if (mapId == MAP_SIGNAL) return "MAP 1 // SIGNAL FIELD";
  if (mapId == MAP_CITY) return "MAP 2 // NEON GRID CITY";
  return "MAP 3 // METRO SYSTEM";
}


// ============================================================
// MENU BACKGROUND FX
// ============================================================
void drawMenuBackground() {
  noStroke();

  for (int i = 0; i < 130; i++) {
    float x = noise(i * 0.17, frameCount * 0.004) * width;
    float y = noise(i * 0.31 + 200, frameCount * 0.004) * height;
    float s = map(noise(i * 0.11 + 400, frameCount * 0.01), 0, 1, 2, 6);

    fill(80, 200, 255, 25);
    ellipse(x, y, s, s);
  }

  scanlineOffset += 0.3;
  stroke(60, 255, 180, 18);
  for (int y = 0; y < height; y += 4) {
    line(0, y + scanlineOffset % 4, width, y + scanlineOffset % 4);
  }

  stroke(80, 140, 255, 18);
  for (int x = 0; x < width; x += 80) {
    line(x, 0, x, height);
  }
  for (int y = 0; y < height; y += 80) {
    line(0, y, width, y);
  }
}


// ============================================================
// BUTTONS / CARDS
// ============================================================
void drawButton(float x, float y, float w, float h, String label, color base, color glow) {
  rectMode(CORNER);

  boolean hover = mouseOverRect(x, y, w, h);

  noStroke();
  fill(0, 130);
  rect(x - 6, y - 6, w + 12, h + 12, 14);

  fill(base);
  rect(x, y, w, h, 14);

  if (hover) {
    noFill();
    stroke(glow);
    strokeWeight(3);
    rect(x - 2, y - 2, w + 4, h + 4, 16);
    noStroke();
  } else {
    noFill();
    stroke(glow, 110);
    strokeWeight(1.5);
    rect(x, y, w, h, 14);
    noStroke();
  }

  fill(255);
  textAlign(CENTER, CENTER);
  textSize(18);
  text(label, x + w/2, y + h/2);
}


void drawMapCard(float x, float y, float w, float h, String smallTitle, String mainTitle, String desc, color c, boolean unlocked, boolean complete) {
  rectMode(CORNER);
  boolean hover = mouseOverRect(x, y, w, h) && unlocked;

  noStroke();
  fill(0, 145);
  rect(x, y, w, h, 16);

  if (unlocked) {
    fill(16, 18, 28);
  } else {
    fill(22, 22, 22);
  }
  rect(x + 8, y + 8, w - 16, h - 16, 14);

  if (hover) {
    stroke(c);
    strokeWeight(3);
  } else if (unlocked) {
    stroke(c, 120);
    strokeWeight(1.5);
  } else {
    stroke(80);
    strokeWeight(1.5);
  }
  noFill();
  rect(x + 8, y + 8, w - 16, h - 16, 14);
  noStroke();

  textAlign(LEFT, TOP);
  if (unlocked) fill(c);
  else fill(120);
  textSize(14);
  text(smallTitle, x + 24, y + 26);

  if (unlocked) fill(255);
  else fill(140);
  textSize(24);
  text(mainTitle, x + 24, y + 58);

  if (unlocked) fill(180, 210, 240);
  else fill(110);
  textSize(15);
  text(desc, x + 24, y + 112);

  if (!unlocked) {
    fill(255, 100);
    textSize(16);
    text("LOCKED", x + w - 100, y + 24);
  } else if (complete) {
    fill(120, 255, 160);
    textSize(16);
    text("COMPLETE", x + w - 130, y + 24);
  }
}


boolean mouseOverRect(float x, float y, float w, float h) {
  return mouseX >= x && mouseX <= x + w && mouseY >= y && mouseY <= y + h;
}


// ============================================================
// CUSTOM CURSOR
// ============================================================
void drawCustomCursor() {
  hint(DISABLE_DEPTH_TEST);
  camera();

  noStroke();
  fill(255, 240);
  ellipse(mouseX, mouseY, 8, 8);

  noFill();
  stroke(80, 220, 255, 180);
  strokeWeight(1.5);
  ellipse(mouseX, mouseY, 18, 18);

  hint(ENABLE_DEPTH_TEST);
}


// ============================================================
// KEY PRESSED
// ============================================================
void keyPressed() {
  if (scene == TITLE) {
    if (keyCode == ENTER || keyCode == RETURN) {
      scene = MAP_SELECT;
    }
    if (key == 'i' || key == 'I') {
      scene = INSTRUCTIONS;
    }
    if (key == 'x' || key == 'X') {
      resetAllMapProgress();
    }
    return;
  }

  if (scene == INSTRUCTIONS) {
    if (key == 'b' || key == 'B') {
      scene = TITLE;
    }
    return;
  }

  if (scene == MAP_SELECT) {
    if (key == '1' && map1Unlocked) startMap(MAP_SIGNAL);
    if (key == '2' && map2Unlocked) startMap(MAP_CITY);
    if (key == '3' && map3Unlocked) startMap(MAP_METRO);
    if (key == 'b' || key == 'B') scene = TITLE;
    return;
  }

  if (scene == WIN) {
    if (key == 'r' || key == 'R') startMap(currentMap);
    if (key == 'm' || key == 'M') scene = MAP_SELECT;

    if (currentMap == MAP_SIGNAL && map2Unlocked && (key == 'n' || key == 'N')) {
      startMap(MAP_CITY);
    }
    if (currentMap == MAP_CITY && map3Unlocked && (key == 'n' || key == 'N')) {
      startMap(MAP_METRO);
    }
    return;
  }

  if (scene == LOSE) {
    if (key == 'r' || key == 'R') startMap(currentMap);
    if (key == 'm' || key == 'M') scene = MAP_SELECT;
    return;
  }

  if (scene == GAMEPLAY) {
    if (key == 'w' || key == 'W') wPressed = true;
    if (key == 's' || key == 'S') sPressed = true;
    if (key == 'a' || key == 'A') aPressed = true;
    if (key == 'd' || key == 'D') dPressed = true;

    if (keyCode == LEFT) leftPressed = true;
    if (keyCode == RIGHT) rightPressed = true;
    if (keyCode == UP) upPressed = true;
    if (keyCode == DOWN) downPressed = true;

    if (key == 't' || key == 'T') showTargetDebug = !showTargetDebug;
    if (key == 'r' || key == 'R') startMap(currentMap);
    if (key == 'm' || key == 'M') scene = MAP_SELECT;

    if (key == ' ' && !spacePressed) {
      if (flyPowerCollected) {
        int now = millis();
        if (now - lastSpaceTapTime < doubleTapWindow) {
          flyingActive = !flyingActive;
          if (!flyingActive) playerY = groundY;
          lastSpaceTapTime = 0;
        } else {
          lastSpaceTapTime = now;
        }
      }
      spacePressed = true;
    }

    if (keyCode == SHIFT) {
      shiftPressed = true;
    }
  }
}


// ============================================================
// KEY RELEASED
// ============================================================
void keyReleased() {
  if (scene != GAMEPLAY) return;

  if (key == 'w' || key == 'W') wPressed = false;
  if (key == 's' || key == 'S') sPressed = false;
  if (key == 'a' || key == 'A') aPressed = false;
  if (key == 'd' || key == 'D') dPressed = false;

  if (keyCode == LEFT) leftPressed = false;
  if (keyCode == RIGHT) rightPressed = false;
  if (keyCode == UP) upPressed = false;
  if (keyCode == DOWN) downPressed = false;

  if (key == ' ') spacePressed = false;
  if (keyCode == SHIFT) shiftPressed = false;
}


// ============================================================
// MOUSE PRESSED
// ============================================================
void mousePressed() {
  if (scene == TITLE) {
    float playX = width/2 - btnW/2;
    float playY = 300;
    float instX = width/2 - btnW/2;
    float instY = 380;
    float resetX = width/2 - btnW/2;
    float resetY = 460;

    if (mouseOverRect(playX, playY, btnW, btnH)) {
      scene = MAP_SELECT;
    } else if (mouseOverRect(instX, instY, btnW, btnH)) {
      scene = INSTRUCTIONS;
    } else if (mouseOverRect(resetX, resetY, btnW, btnH)) {
      resetAllMapProgress();
    }
  } else if (scene == INSTRUCTIONS) {
    float backX = width/2 - btnW/2;
    float backY = height - 120;
    if (mouseOverRect(backX, backY, btnW, btnH)) {
      scene = TITLE;
    }
  } else if (scene == MAP_SELECT) {
    float gap = 36;
    float totalW = cardW * 3 + gap * 2;
    float startX = width/2 - totalW/2;
    float y = 240;

    if (mouseOverRect(startX, y, cardW, cardH) && map1Unlocked) {
      startMap(MAP_SIGNAL);
    } else if (mouseOverRect(startX + cardW + gap, y, cardW, cardH) && map2Unlocked) {
      startMap(MAP_CITY);
    } else if (mouseOverRect(startX + (cardW + gap) * 2, y, cardW, cardH) && map3Unlocked) {
      startMap(MAP_METRO);
    }

    float backX = width/2 - btnW/2;
    float backY = height - 120;
    if (mouseOverRect(backX, backY, btnW, btnH)) {
      scene = TITLE;
    }
  } else if (scene == WIN) {
    float replayX = width/2 - btnW/2;
    float replayY = 340;
    float selectX = width/2 - btnW/2;
    float selectY = 420;

    if (mouseOverRect(replayX, replayY, btnW, btnH)) {
      startMap(currentMap);
    } else if (mouseOverRect(selectX, selectY, btnW, btnH)) {
      scene = MAP_SELECT;
    } else if (currentMap == MAP_SIGNAL && map2Unlocked && mouseOverRect(width/2 - btnW/2, 500, btnW, btnH)) {
      startMap(MAP_CITY);
    } else if (currentMap == MAP_CITY && map3Unlocked && mouseOverRect(width/2 - btnW/2, 500, btnW, btnH)) {
      startMap(MAP_METRO);
    }
  } else if (scene == LOSE) {
    float retryX = width/2 - btnW/2;
    float retryY = 360;
    float selectX = width/2 - btnW/2;
    float selectY = 440;

    if (mouseOverRect(retryX, retryY, btnW, btnH)) {
      startMap(currentMap);
    } else if (mouseOverRect(selectX, selectY, btnW, btnH)) {
      scene = MAP_SELECT;
    }
  }
}

// EXIT HANDLER
@Override
public void exit() {
  // Tell Max the game is no longer active
  sendSceneNow(TITLE);   // 0

  // Give OSC a brief moment to leave the app before shutdown
  delay(100);

  super.exit();
}
