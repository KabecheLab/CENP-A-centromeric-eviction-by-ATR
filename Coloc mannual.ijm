Dialog.create("Welcome to Coloc Manual");
Dialog.addChoice("Analysis Type", newArray("Colocalization"), "Colocalization");
Dialog.show();
analysisType = Dialog.getChoice();

if (analysisType == "Colocalization") {
    Dialog.create("Colocalization Settings");
    Dialog.addMessage("Colocalizes CENP-A to UBTF");
    Dialog.addNumber("DAPI Channel:", 2);
    Dialog.addNumber("CENP-A Channel:", 3);
    Dialog.addNumber("UBTF Channel:", 2);
    Dialog.show();

    DAPIChannel = Dialog.getNumber();
    CENPAChannel = Dialog.getNumber();
    UBTFChannel = Dialog.getNumber();
}

mainDir = getDirectory("Choose the main directory containing subdirectories");
folderList = getFileList(mainDir);

for (folderIndex = 0; folderIndex < folderList.length; folderIndex++) {

    folderPath = mainDir + folderList[folderIndex];

    if (!File.isDirectory(folderPath)) {
        continue;
    }

    fileList = getFileList(folderPath);

    for (fileIndex = 0; fileIndex < fileList.length; fileIndex++) {

        path = folderPath + fileList[fileIndex];

        if (endsWith(fileList[fileIndex], ".csv")) {
            continue;
        }

        run("Bio-Formats Importer", 
            "open=[" + path + "] autoscale color_mode=Default view=Hyperstack stack_order=XYCZT");

        filename = getTitle();
        imageName = fileList[fileIndex].substring(0, fileList[fileIndex].lastIndexOf("."));

        if (analysisType == "Colocalization") {

            selectWindow(filename);
            Stack.setChannel(DAPIChannel);

            roiManager("reset");
            keepGoing = true;

            while (keepGoing) {
                setTool("freehand");
                waitForUser("Draw an ROI around a nucleus");

                roiManager("Add");
                run("Select None");
                roiManager("Show All with labels");

                Dialog.create("ROI Options");
                Dialog.addMessage("Keep going?");
                Dialog.addChoice("Action:", newArray("Yes", "Done"), "Yes");
                Dialog.show();

                userChoice = Dialog.getChoice();

                if (userChoice == "Done") {
                    keepGoing = false;
                }
            }

            roiCount = roiManager("count");

            if (roiCount == 0) {
                showMessage("No ROIs found", "Skipping this image because no ROI was recorded.");
                close(filename);
                continue;
            }

            for (i = 0; i < roiCount; i++) {
                roiManager("select", i);

                selectWindow(filename);
                run("Duplicate...", "title=CENPA duplicate channels=" + CENPAChannel);
                run("Subtract Background...", "rolling=200");

                selectWindow(filename);
                run("Duplicate...", "title=UBTF duplicate channels=" + UBTFChannel);
                run("Subtract Background...", "rolling=200");

                run("Colocalization Threshold",
                    "channel_1=CENPA channel_2=UBTF use=[Channel 1] channel=[Red : Green] " +
                    "set pearson's pearson's_0 pearson's_1 mander's mander's_0");

                close("CENPA");
                close("UBTF");
            }

            if (isOpen("Results")) {
                selectWindow("Results");
                saveAs("Results", folderPath + imageName + "_r.csv");
                close("Results");
            }

            roiManager("deselect");
            roiManager("delete");

            if (isOpen("ROI Manager")) {
                close("ROI Manager");
            }
        }

        close(filename);
    }
}