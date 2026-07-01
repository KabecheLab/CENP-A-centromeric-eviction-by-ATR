Dialog.create("Welcome to Craq Plus");
Dialog.addChoice("Analysis Type", newArray("Craq Plus"), "Craq Plus");
Dialog.show();
analysisType = Dialog.getChoice();

if (analysisType == "Craq Plus") {
    Dialog.create("Craq Plus Settings");
    Dialog.addMessage("Records CENP-A Intensity");
    Dialog.addNumber("DAPI Channel:", 3);
    Dialog.addNumber("FOCI Channel:", 1);
    Dialog.addNumber("Measurement Channel:", 2);
    Dialog.addNumber("CENP-A Threshold Channel:", 2);
    Dialog.addCheckbox("Enable Batch Mode", true);
    Dialog.show();    

    DAPIChannel = Dialog.getNumber();
    FOCIChannel = Dialog.getNumber();
    MEASUREChannel = Dialog.getNumber();
    THRESHCHANNEL = Dialog.getNumber();
    batchMode = Dialog.getCheckbox();
} 

if (batchMode) {
    setBatchMode(true);
}

mainDir = getDirectory("Choose the main directory containing subdirectories");
folderList = getFileList(mainDir);
for (folderIndex = 0; folderIndex < folderList.length; folderIndex++) {
    folderPath = mainDir + folderList[folderIndex] + "/";
    if (File.isDirectory(folderPath)) {
        fileList = getFileList(folderPath);
        for (fileIndex = 0; fileIndex < fileList.length; fileIndex++) {
            path = folderPath + fileList[fileIndex];
            if (endsWith(fileList[fileIndex], ".csv")) {
                continue;
            }
            run("Bio-Formats Importer", "open=[" + path + "] autoscale color_mode=Default rois_import=[ROI manager] view=Hyperstack stack_order=XYCZT");
            filename = getTitle();
            imageName = fileList[fileIndex].substring(0, fileList[fileIndex].lastIndexOf("."));

            if (analysisType == "Craq Plus") {
                roiManager("reset");

                selectWindow(filename);
                Stack.setChannel(FOCIChannel);
                run("Duplicate...", "title=Mask duplicate channels=" + DAPIChannel);
                setAutoThreshold("Huang 2 dark");
                run("Convert to Mask");
                run("Shape Smoothing", "relative_proportion_fds=2 absolute_number_fds=2 keep=[Relative_proportion of FDs] black");
                run("Analyze Particles...", "size=100-800 circularity=0.65-1.00 exclude add");
                run("Fill Holes");
                run("16-bit");
                run("Multiply...", "value=257.000");

                selectWindow(filename);
                run("Duplicate...", "title=Ref duplicate channels=" + FOCIChannel);
                run("Bandpass Filter...", "filter_large=10 filter_small=1 suppress=None tolerance=5 autoscale");
                run("16-bit");

                imageCalculator("AND", "Ref", "Mask");
                close("Mask");
                run("Auto Threshold", "method=Yen white");

                run("Set Measurements...", "area mean min integrated display redirect=None decimal=4");

                DAPIcount = roiManager("count");
                for (i = DAPIcount - 1; i >= 0; i--) {
                    roiManager("select", i);
                    selectWindow(filename);
                    run("Duplicate...", "title=THRESH duplicate channels=" + THRESHCHANNEL);
                    run("Measure");
                    maxCENPA = getResult("Max", nResults - 1);
                    close("THRESH");
                    
                    if (maxCENPA < 1) {
                        roiManager("Delete");
                    }
                }

                if (isOpen("Results")) {
                    selectWindow("Results");
                    close("Results");
                }

                DAPIcount = roiManager("count");

                if (DAPIcount == 0) {
                    close(filename);
                    close("Ref");
                    continue;
                }

                run("Set Measurements...", "area mean min integrated display redirect=None decimal=4");
                for (i = 0; i < DAPIcount; i++) {
                    selectWindow("Ref");
                    roiManager("Show All");
                    roiManager("select", i);
                    run("Duplicate...", "title=ROI");

                    selectWindow(filename);
                    roiManager("Show All");
                    roiManager("select", i); 
                    k = i + 1;
                    run("Duplicate...", "title=nucleus" + k + " duplicate channels=" + MEASUREChannel);

                    selectWindow("ROI");
                    run("Analyze Particles...", "size=0.05-4 circularity=0.01-1 add");
                    close("ROI");
                    selectWindow("nucleus" + k);
                    run("Subtract Background...", "rolling=200");
                    roiManager("Show All");

                    CENPAcount = roiManager("count");
                    for (j = CENPAcount - 1; j >= DAPIcount; j--) {
                        roiManager("select", j);
                        run("Measure");
                        roiManager("Delete");
                    }
                    close("nucleus" + k);
                }

                if (isOpen("Results")) {
                    selectWindow("Results");
                    saveAs("Results", folderPath + imageName + "_craqplus.csv");
                    close("Results");
                }

                roiManager("deselect");
                roiManager("reset");
                close("Ref");
            }

            close(filename);
        }
    }
}

if (batchMode) {
    setBatchMode(false);
}
